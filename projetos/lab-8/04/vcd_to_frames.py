#!/usr/bin/env python3
"""
vcd_to_frames.py -- Laboratorio 8, Questao 4

Le o .vcd gerado pela simulacao de tb_ball_logic.vhd (GHDL/ModelSim) e
reconstroi visualmente o framebuffer (128x96 por padrao) como imagem PNG
e/ou GIF animado -- permite VER o rastro da bola e a mudanca de cor sem
precisar de hardware nem de monitor VGA.

Uso:
    python3 vcd_to_frames.py caminho/para/tb_ball_logic.vcd [opcoes]

Opcoes:
    --width N        largura do framebuffer em pixels (default: 128)
    --height N       altura do framebuffer em pixels (default: 96)
    --scale N        fator de ampliacao de cada pixel na imagem final (default: 6)
    --frames N       numero de quadros para o GIF animado (default: 30; 0 = so a imagem final)
    --out PREFIXO    prefixo dos arquivos de saida (default: preview)

Gera:
    PREFIXO_final.png   -- estado final do framebuffer (rastro completo)
    PREFIXO_anim.gif     -- animacao do rastro sendo desenhado (se --frames > 0)

NOTA sobre cores: assume que data_in(2 downto 0) mapeia bit a bit para
R,G,B (bit2=R, bit1=G, bit0=B), cada um ligado (255) ou desligado (0) --
essa e' a convencao mais comum para um esquema de 3 bits de cor, mas
confira contra o vgacon real se as cores nao baterem com o que aparece
na placa.
"""
import sys
import argparse
import re

try:
    from PIL import Image
except ImportError:
    print("Este script precisa da biblioteca Pillow: pip install Pillow --break-system-packages")
    sys.exit(1)


def parse_vcd(path):
    """Le o VCD e retorna uma lista de eventos (tempo_fs, sinal, valor_str),
    para os sinais de interesse (write_enable, data_in, e o endereco de
    escrita), buscando em QUALQUER profundidade de escopo -- em
    tb_ball_logic esses sinais ficam no topo do testbench, mas em
    tb_ball_vgacon (teste de integracao completo) eles ficam la' dentro,
    em uut.logica. Se houver mais de um escopo valido, usa o PRIMEIRO
    encontrado e avisa.

    O endereco de escrita pode aparecer como "write_addr_slv"
    (std_logic_vector, adicionado aos testbenches especificamente para
    isso) ou "write_addr" (o sinal integer original).

    IMPORTANTE: alguns simuladores (ModelSim/Questa observado assim) NAO
    despejam um std_logic_vector como UM UNICO sinal multi-bit no VCD --
    em vez disso, "quebram" o vetor em varios $var de 1 bit cada, todos
    com o MESMO nome textual (ex.: tres entradas "data_in", uma por bit),
    diferenciadas so por um indice "[N]" que vem como TOKEN SEPARADO antes
    do "$end" (diferente do GHDL, que concatena o range no proprio nome,
    ex.: "data_in[2:0]", como UM UNICO sinal multi-bit). Esta funcao trata
    os dois formatos, reconstruindo o valor multi-bit a partir dos bits
    individuais quando necessario."""
    with open(path) as f:
        content = f.read()

    lines = content.splitlines()

    ADDR_ALIASES = ("write_addr_slv", "write_addr")  # em ordem de preferencia
    ALVOS = ("write_enable", "data_in", "write_addr")

    # --- Fase 1: mapear cada sig_id para (escopo, nome_normalizado, indice_de_bit) ---
    scope_stack = []
    sig_id_info = {}  # sig_id -> (escopo, nome_normalizado, indice_de_bit_ou_None)
    presenca = {}     # escopo -> {nome_normalizado: [(indice_ou_None, sig_id), ...]}
    todos_sinais_por_escopo = {}  # escopo -> [(nome_completo, tipo), ...] (so para diagnostico)

    for line in lines:
        line = line.strip()
        if line.startswith('$scope'):
            parts = line.split()
            scope_stack.append(parts[2])
        elif line.startswith('$upscope'):
            scope_stack.pop()
        elif line.startswith('$var'):
            parts = line.split()
            # $var <tipo> <largura> <id> <nome> [indice] $end
            sig_type = parts[1]
            sig_id = parts[3]
            ref_name = parts[4]
            # indice de bit: pode vir concatenado no NOME (GHDL: "data_in[2:0]",
            # um unico sinal multi-bit -- nesse caso NAO tratamos como bit
            # individual) ou como token SEPARADO antes do "$end" (ModelSim,
            # ao quebrar um vetor em N sinais de 1 bit: "data_in [2] $end")
            indice_token = parts[5] if len(parts) >= 6 and parts[5] != '$end' else None

            base_name = ref_name.split('[')[0]
            escopo = tuple(scope_stack)
            nome_exibicao = ref_name + (f" {indice_token}" if indice_token else "")
            todos_sinais_por_escopo.setdefault(escopo, []).append((nome_exibicao, sig_type))

            if base_name in ("write_enable", "data_in"):
                nome_normalizado = base_name
            elif base_name in ADDR_ALIASES:
                nome_normalizado = "write_addr"
            else:
                continue

            bit_idx = None
            if indice_token is not None:
                m = re.match(r'\[(\d+)\]$', indice_token)
                if m:
                    bit_idx = int(m.group(1))

            sig_id_info[sig_id] = (escopo, nome_normalizado, bit_idx)
            presenca.setdefault(escopo, {}).setdefault(nome_normalizado, []).append((bit_idx, sig_id))

    # Escolhe o(s) escopo(s) que tem os sinais necessarios juntos (evita
    # misturar sinais de escopos diferentes por coincidencia de nome)
    escopos_completos = [e for e, sinais in presenca.items()
                         if set(ALVOS) <= sinais.keys()]

    if not escopos_completos:
        print("AVISO: nao encontrei um escopo com write_enable + data_in + (write_addr_slv ou write_addr) juntos.")
        if presenca:
            print("Escopos com ALGUM desses sinais, e TODOS os sinais existentes nesses escopos")
            print("(confira se o sinal de endereco aparece com outro nome/tipo):")
            for e in presenca:
                print("  Escopo:", ".".join(e))
                print("    Encontrados (dos alvos):", sorted(presenca[e].keys()))
                print("    TODOS os sinais neste escopo (nome: tipo):")
                for nome, tipo in todos_sinais_por_escopo.get(e, []):
                    print(f"      {nome}: {tipo}")
        return []

    if len(escopos_completos) > 1:
        print(f"AVISO: encontrei {len(escopos_completos)} escopos com os sinais necessarios -- usando o primeiro:")
        for e in escopos_completos:
            print("  ", ".".join(e))

    escopo_usado = escopos_completos[0]
    print("Lendo sinais do escopo:", ".".join(escopo_usado))

    # Para cada nome alvo neste escopo: se so' ha' UMA entrada (indice=None),
    # e' um sinal escalar OU um vetor completo numa unica linha (GHDL) --
    # tratamos o valor bruto como veio. Se ha' VARIAS entradas com indice,
    # e' um vetor quebrado bit a bit (ModelSim) -- precisamos reconstruir.
    largura_por_nome = {}
    sig_id_relevantes = {}  # sig_id -> (nome, indice_ou_None)
    for nome, entradas in presenca[escopo_usado].items():
        for idx, sig_id in entradas:
            sig_id_relevantes[sig_id] = (nome, idx)
        indices_numericos = [idx for idx, _ in entradas if idx is not None]
        if indices_numericos:
            largura_por_nome[nome] = max(indices_numericos) + 1
            print(f"    (nota: '{nome}' veio quebrado em {len(indices_numericos)} sinais de 1 bit no VCD -- reconstruindo)")

    # --- Fase 2: extrair eventos de mudanca de valor ---
    events = []  # (tempo_fs, nome_sinal, valor_binario_str)
    current_time = 0
    max_time_visto = 0
    contagem_por_sinal = {k: 0 for k in ALVOS}
    bits_atuais = {}  # nome -> {indice: '0'/'1'/...}

    def bits_para_string(nome):
        largura = largura_por_nome[nome]
        estado = bits_atuais.setdefault(nome, {})
        return ''.join(estado.get(i, 'x') for i in range(largura - 1, -1, -1))

    for line in lines:
        line = line.strip()
        if not line:
            continue
        if line.startswith('#'):
            current_time = int(line[1:])
            max_time_visto = max(max_time_visto, current_time)
        elif line.startswith('b'):
            # formato: b<binario> <id>  (vetor completo numa linha so -- GHDL)
            m = re.match(r'b([01xXzZ]+)\s+(\S+)', line)
            if m:
                val, sig_id = m.group(1), m.group(2)
                if sig_id in sig_id_relevantes:
                    nome, idx = sig_id_relevantes[sig_id]
                    if idx is None:
                        events.append((current_time, nome, val))
                    else:
                        # caso raro: um bit individual vindo em formato 'b...'
                        bits_atuais.setdefault(nome, {})[idx] = val[-1]
                        events.append((current_time, nome, bits_para_string(nome)))
                    contagem_por_sinal[nome] += 1
        elif line[0] in '01xXzZ':
            # sinal de 1 bit: "0<id>" ou "1<id>" sem espaco
            val, sig_id = line[0], line[1:]
            if sig_id in sig_id_relevantes:
                nome, idx = sig_id_relevantes[sig_id]
                if idx is None:
                    # escalar de verdade (write_enable) -- usa direto
                    events.append((current_time, nome, val))
                else:
                    # 1 bit de um vetor quebrado (ModelSim) -- atualiza
                    # esse bit e reconstroi a string completa
                    bits_atuais.setdefault(nome, {})[idx] = val
                    events.append((current_time, nome, bits_para_string(nome)))
                contagem_por_sinal[nome] += 1

    print(f"Diagnostico: ultimo timestamp visto no VCD inteiro = {max_time_visto} fs")
    print(f"Diagnostico: total de MUDANCAS DE VALOR capturadas por sinal (nao e' o mesmo que numero de ciclos):")
    for nome, qtd in contagem_por_sinal.items():
        print(f"    {nome}: {qtd} mudancas de valor")
    if events:
        ultimo_tempo_evento = max(e[0] for e in events)
        print(f"Diagnostico: ultimo evento relevante (write_enable/write_addr/data_in) em t={ultimo_tempo_evento} fs")
        if max_time_visto > 0 and ultimo_tempo_evento < max_time_visto * 0.9:
            print("    ATENCAO: os sinais monitorados PARARAM de mudar bem antes do fim da simulacao --")
            print("    isso sugere que a simulacao (ou o testbench) parou de progredir em algum ponto,")
            print("    nao que faltou tempo de execucao.")

    return events


def bits_to_rgb(data_in_bits):
    """data_in(2 downto 0) -> RGB. bit2=R, bit1=G, bit0=B (ver nota no topo)."""
    if 'x' in data_in_bits.lower() or 'z' in data_in_bits.lower():
        return (128, 128, 128)  # cinza para valores indefinidos (nao deveria aparecer numa sim. real)
    v = int(data_in_bits, 2)
    r = 255 if (v & 0b100) else 0
    g = 255 if (v & 0b010) else 0
    b = 255 if (v & 0b001) else 0
    return (r, g, b)


def render(events, width, height, scale, num_frames, out_prefix):
    # Estado corrente dos 3 sinais, atualizado conforme os eventos chegam
    cur_write_enable = '0'
    cur_write_addr = 0
    cur_data_in = '000'

    framebuffer = [[(0, 0, 0)] * width for _ in range(height)]

    # Agrupa eventos por timestamp (varios sinais podem mudar no mesmo
    # instante -- so aplicamos a escrita DEPOIS de atualizar todos eles)
    events_by_time = {}
    for t, name, val in events:
        events_by_time.setdefault(t, []).append((name, val))

    total_writes = 0
    snapshot_every = None
    frames = []
    log_escritas = []  # (tempo, addr, data_in_bits) -- para diagnostico

    sorted_times = sorted(events_by_time.keys())

    for idx, t in enumerate(sorted_times):
        for name, val in events_by_time[t]:
            if name == "write_enable":
                cur_write_enable = val
            elif name == "write_addr":
                cur_write_addr = int(val, 2) if val.isdigit() or all(c in '01' for c in val) else 0
            elif name == "data_in":
                cur_data_in = val

        if cur_write_enable == '1':
            addr = cur_write_addr
            if 0 <= addr < width * height:
                y, x = divmod(addr, width)
                framebuffer[y][x] = bits_to_rgb(cur_data_in)
                total_writes += 1
                log_escritas.append((t, addr, cur_data_in))

        if num_frames > 0 and (idx % max(1, len(sorted_times) // num_frames) == 0):
            img = Image.new("RGB", (width, height))
            for yy in range(height):
                for xx in range(width):
                    img.putpixel((xx, yy), framebuffer[yy][xx])
            frames.append(img.resize((width * scale, height * scale), Image.NEAREST))

    if log_escritas:
        print(f"Diagnostico: log das escritas de pixel (tempo_fs, endereco, cor) -- {len(log_escritas)} no total")
        if len(log_escritas) <= 16:
            amostra = log_escritas
        else:
            amostra = log_escritas[:8] + ["..."] + log_escritas[-8:]
        for item in amostra:
            print("   ", item)

    # Imagem final
    final_img = Image.new("RGB", (width, height))
    for yy in range(height):
        for xx in range(width):
            final_img.putpixel((xx, yy), framebuffer[yy][xx])
    final_img = final_img.resize((width * scale, height * scale), Image.NEAREST)
    final_path = f"{out_prefix}_final.png"
    final_img.save(final_path)
    print(f"Imagem final salva em: {final_path}  ({total_writes} escritas de pixel processadas)")

    if num_frames > 0 and frames:
        gif_path = f"{out_prefix}_anim.gif"
        frames.append(final_img)  # garante que o ultimo quadro e' o estado final
        frames[0].save(gif_path, save_all=True, append_images=frames[1:], duration=80, loop=0)
        print(f"Animacao salva em: {gif_path}  ({len(frames)} quadros)")


def main():
    ap = argparse.ArgumentParser(description="Converte um VCD de tb_ball_logic em preview visual (PNG/GIF)")
    ap.add_argument("vcd_path")
    ap.add_argument("--width", type=int, default=128)
    ap.add_argument("--height", type=int, default=96)
    ap.add_argument("--scale", type=int, default=6)
    ap.add_argument("--frames", type=int, default=30)
    ap.add_argument("--out", default="preview")
    args = ap.parse_args()

    events = parse_vcd(args.vcd_path)
    if not events:
        print("Nenhum evento de write_enable/write_addr/data_in encontrado no VCD.")
        print("Confira se o VCD foi gerado a partir de tb_ball_logic (ou de um testbench com esses")
        print("mesmos nomes de sinal no escopo de topo).")
        sys.exit(1)

    render(events, args.width, args.height, args.scale, args.frames, args.out)


if __name__ == "__main__":
    main()
