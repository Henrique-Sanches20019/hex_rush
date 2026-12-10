/* main.s - HexRush: tratador de exceção, inicialização e laço principal (MÓDULO 1)
 *
 * IMPORTANTE: main.s precisa ser o PRIMEIRO arquivo da lista do projeto no Altera
 * Monitor, porque o tratador usa .org 0x20 (o endereço das exceções) e só fica em
 * 0x20 se este código for o primeiro a ser ligado na memória.
 *
 * Organização do projeto:
 *   constantes.s  endereços, períodos, pontos, estados (incluído por todos)
 *   main.s        tratador de exceção, _start e laço de polling SW[17:14] -> HEX0
 *   timer.s       MÓDULO 2 e 7: interrupção do timer (alvo anda), aceleração e configuração
 *   botoes.s      MÓDULO 4: interrupção dos botões (KEY1 start, KEY2 pause, KEY3 chute)
 *   alvo.s        apagar/desenhar o alvo nos displays e passar para o próximo número
 *   jogo.s        MÓDULO 6 e 8: match alvo x chute, pontuação e mensagens da jogada
 *   leds.s        MÓDULO 3 e 5: próximo alvo (LEDR), vidas (LEDG) e regra do unário
 *   uart.s        MÓDULO 8: envio de caracteres, strings e números pela JTAG UART
 *   dados.s       tabelas (posições dos displays, sequência, 7 segmentos) e vetor ACERTOS
 *
 * Estado do jogo (r23):
 *   PARADO   = aguardando KEY1 (é como o programa começa; também é o estado de fim de jogo)
 *   RODANDO  = alvo andando a cada tick do timer
 *   PAUSADO  = alvo parado; o timer continua contando, mas o tick é ignorado,
 *              e HEX0 fica congelado (o jogador não consegue mudar o chute no display)
 *
 * Mapa de registradores (vale para todos os arquivos):
 *   Laço principal: r5 = endereço de HEX3-HEX0     r6 = switches
 *                   r7 = base da tabela "vector"   r4, r16 = temporários
 *   Interrupções e sub-rotinas: r8-r12, r14, r15 = temporários
 *              r13 = cópia do ipending (reservado ao tratador de exceção)
 *              r2  = quantidade de acertos guardados no vetor ACERTOS
 *              r3  = número da rodada (jogadas feitas na partida)
 *              r17 = vidas restantes (não pode ser r24: r24 é o et, sobrescrito em toda interrupção)
 *              r18 = período atual do timer (em ciclos; diminui a cada acerto)
 *              r19 = pontos
 *              r20 = índice do alvo na sequência
 *              r21 = posição do alvo (7 = HEX7 ... 1 = HEX1)
 *              r22 = valor (0..F) do alvo atual
 *              r23 = estado do jogo (PARADO / RODANDO / PAUSADO)
 *   r24-r31 são reservados (et, bt, gp, sp, fp, ea, ba, ra): não usar como variáveis.
 *   Pilha: as sub-rotinas que chamam outras salvam o ra na pilha.
 */
.include "constantes.s"

/* ---------- Exception handler (mesmo esqueleto do lab5, agora com IRQ0 e IRQ1) ---------- */
.org    0x20
    rdctl   et, ipending
    beq     et, r0, OTHER_EXCEPTIONS
    subi    ea, ea, 4

    mov     r13, et             # guarda o ipending: EXT_IRQ0 usa et como temporário
    andi    et, r13, 1          # IRQ 0 -> timer
    beq     et, r0, TESTA_IRQ1
    call    EXT_IRQ0            # Módulo 2
TESTA_IRQ1:
    andi    et, r13, 2          # IRQ 1 -> pushbuttons
    beq     et, r0, OTHER_INTERRUPTS
    call    EXT_IRQ1            # Módulo 4
OTHER_INTERRUPTS:
    br      END_HANDLER
OTHER_EXCEPTIONS:
END_HANDLER:
    eret

/* ---------- main() ---------- */
.global _start
_start:
    movia   sp, STACK           # pilha (usada por EXT_IRQ0 e EXT_IRQ1 para salvar o ra)

    # ===== Inicialização do MÓDULO 1 =====
    movia   r5, HEX3_HEX0       # displays HEX3-HEX0
    movia   r6, SWITCHES        # switches
    movia   r7, vector          # base da tabela de 7 segmentos

    # ===== Estado inicial: aguardando KEY1, tela limpa, 3 vidas =====
    movi    r23, PARADO
    mov     r20, r0             # índice do alvo = 0
    movi    r21, 7              # posição = HEX7 (APAGA_ALVO precisa de uma posição válida)
    movi    r17, VIDAS_INICIAIS
    mov     r19, r0             # pontos = 0
    mov     r3, r0              # rodada = 0
    mov     r2, r0              # nenhum acerto guardado
    stwio   r0, 0(r5)           # apaga HEX3-HEX0 (HEX0 volta a mostrar os switches já no POLLING)
    movia   r8, HEX7_HEX4
    stwio   r0, 0(r8)           # apaga HEX7-HEX4
    movia   r8, LEDR
    stwio   r0, 0(r8)           # apaga LEDs vermelhos (o próximo alvo só aparece com o jogo)
    call    ATUALIZA_VIDAS      # LEDG mostra as 3 vidas

    # Configuração do timer com o período inicial
    movia   r18, PERIODO
    call    CONFIGURA_TIMER

    # Configuração dos botões (igual ao lab5): limpa capturas antigas e habilita KEY1, KEY2 e KEY3
    movia   r8, KEYS_EDGE
    stwio   r0, 0(r8)
    movia   r8, KEYS_MASK
    movi    r9, 0xE             # bits 1, 2 e 3 -> KEY1, KEY2 e KEY3
    stwio   r9, 0(r8)

    # Habilita interrupção: do mais específico (IRQ0 = timer, IRQ1 = botões) ao mais geral (PIE)
    movi    r9, 0x3
    wrctl   ienable, r9
    movi    r9, 0x1
    wrctl   status, r9

/* ============================================================
 * MÓDULO 1 - SW[17:14] -> HEX0 (polling)
 * Com o jogo PAUSADO, HEX0 fica congelado: o laço não lê os switches nem
 * escreve no display. Ao despausar, HEX0 volta a seguir os switches.
 * ============================================================ */
POLLING:
    movi    r4, PAUSADO
    beq     r23, r4, POLLING    # pausado: não atualiza HEX0 (r23 é alterado pela interrupção do KEY2)
    ldwio   r4, 0(r6)           # lê os switches
    srli    r4, r4, 14          # SW[17:14] -> bits 3..0
    andi    r4, r4, 0xF
    add     r16, r7, r4         # endereço de vector[valor]
    ldb     r16, 0(r16)         # código 7 segmentos
    stb     r16, 0(r5)          # byte 0 da porta -> só HEX0 muda; o alvo nos outros bytes fica intacto
    br      POLLING
.end
