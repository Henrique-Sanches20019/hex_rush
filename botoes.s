/* botoes.s - MÓDULO 4: interrupção dos pushbuttons (IRQ1)
 *   EXT_IRQ1  KEY1 = start/restart, KEY2 = pause/unpause, KEY3 = chute antecipado
 */
.include "constantes.s"

.global EXT_IRQ1

/* ============================================================
 * MÓDULO 4 - Botões (chamado pela interrupção dos pushbuttons)
 *   KEY1: inicia/reinicia a partida (volta ao começo da sequência, 3 vidas).
 *   KEY2: pausa/despausa (só tem efeito com o jogo RODANDO ou PAUSADO).
 *   KEY3: chute antecipado (só com o jogo RODANDO e o alvo ainda antes de HEX1).
 * Rodar dentro da interrupção garante que o estado nunca muda no meio de um passo do timer.
 * ============================================================ */
EXT_IRQ1:
    subi    sp, sp, 4
    stw     ra, 0(sp)           # salva ra

    movia   r8, KEYS_EDGE
    ldwio   r9, 0(r8)           # r9 = botões pressionados (edge capture)
    stwio   r0, 0(r8)           # reseta o edge bits para que ele volte no modo espera

    andi    r10, r9, 0x2        # máscara para KEY1
    beq     r10, r0, TESTA_KEY2

    # --- KEY1: start/restart ---
    call    APAGA_ALVO          # tira da tela o alvo da partida anterior (se houver)
    mov     r20, r0             # volta ao começo da sequência
    movi    r21, 7              # alvo surge em HEX7
    movia   r8, sequence
    ldb     r22, 0(r8)          # r22 = sequence[0]
    call    DESENHA_ALVO
    call    ATUALIZA_PROXIMO    # LEDR mostra o 2º número da sequência
    movi    r17, VIDAS_INICIAIS # vidas voltam a 3
    mov     r19, r0             # pontos voltam a 0
    mov     r3, r0              # rodada volta a 0
    mov     r2, r0              # sequência de acertos começa vazia
    movia   r11, MSG_INICIO
    call    ENVIA_STRING        # avisa no terminal que uma partida começou
    call    ATUALIZA_VIDAS
    movia   r18, PERIODO        # velocidade volta à inicial
    call    CONFIGURA_TIMER     # e a contagem recomeça: o 1º passo vem um período depois do KEY1
    movi    r23, RODANDO
    br      FIM_IRQ1            # se KEY2 veio junto, o restart tem prioridade

TESTA_KEY2:
    andi    r10, r9, 0x4        # máscara para KEY2
    beq     r10, r0, TESTA_KEY3

    # --- KEY2: pause/unpause ---
    movi    r11, RODANDO
    beq     r23, r11, PAUSA     # rodando -> pausa
    movi    r11, PAUSADO
    bne     r23, r11, TESTA_KEY3 # parado (antes do início ou fim de jogo): ignora
    movi    r23, RODANDO        # pausado -> retoma
    br      TESTA_KEY3
PAUSA:
    movi    r23, PAUSADO

TESTA_KEY3:
    andi    r10, r9, 0x8        # máscara para KEY3 (r9 continua com os botões lidos)
    beq     r10, r0, FIM_IRQ1

    # --- KEY3: chute antecipado ---
    movi    r11, RODANDO
    bne     r23, r11, FIM_IRQ1  # só vale com o jogo rodando (não pausado nem parado)
    movi    r11, 1
    beq     r21, r11, FIM_IRQ1  # alvo já em HEX1: já foi comparado automaticamente
    call    COMPARA_ALVO        # compara o alvo com SW[17:14]
    movi    r11, RODANDO
    bne     r23, r11, FIM_IRQ1  # perdeu a última vida: fim de jogo, o alvo fica onde está
    call    PROXIMO_ALVO        # o próximo número entra na hora, de qualquer forma

FIM_IRQ1:
    ldw     ra, 0(sp)           # restaura ra
    addi    sp, sp, 4
    ret
.end
