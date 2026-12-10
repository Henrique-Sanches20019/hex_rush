/* leds.s - MÓDULO 3 (próximo alvo nos LEDR) e MÓDULO 5 (vidas nos LEDG)
 *   ATUALIZA_PROXIMO  mostra o próximo alvo em unário nos LEDs vermelhos
 *   ATUALIZA_VIDAS    mostra as vidas em unário nos LEDs verdes
 *   PERDE_VIDA        tira uma vida; se zerar, termina o jogo e apaga o alvo
 *   ACENDE_N_LEDS     regra do unário, usada pelas duas acima
 * As três primeiras terminam com br para ACENDE_N_LEDS (mesmo arquivo), cujo ret
 * volta direto para quem as chamou.
 */
.include "constantes.s"

.global ATUALIZA_PROXIMO
.global ATUALIZA_VIDAS
.global PERDE_VIDA

/* ============================================================
 * MÓDULO 3 - Próximo alvo nos LEDs vermelhos (unário)
 * Entrada: r20 = índice do alvo atual. Altera: r11, r14, r15.
 * Valor n do próximo número -> máscara com n bits em 1 (n=0 apaga tudo, n=F acende 15).
 * ============================================================ */
ATUALIZA_PROXIMO:
    addi    r14, r20, 1         # índice do próximo alvo
    andi    r14, r14, 0xF       # circular, como em PROXIMO_ALVO
    movia   r15, sequence
    add     r15, r15, r14
    ldb     r14, 0(r15)         # r14 = n = próximo valor (0..F)
    movia   r15, LEDR           # r15 = porta onde a máscara será escrita
    br      ACENDE_N_LEDS       # desvio direto: o ret de lá volta para quem chamou ATUALIZA_PROXIMO

/* ============================================================
 * MÓDULO 5 - Vidas nos LEDs verdes (unário)
 * Entrada: r17 = vidas. Altera: r11, r14, r15.
 * ============================================================ */
ATUALIZA_VIDAS:
    mov     r14, r17            # n = vidas
    movia   r15, LEDG           # porta dos LEDs verdes
    br      ACENDE_N_LEDS

# Jogador errou: perde uma vida. Se zerar, o jogo termina (volta a PARADO; KEY1 reinicia).
# Chamada por COMPARA_ALVO quando o chute erra. No fim de jogo, também apaga o alvo.
# Altera: r9, r10, r11, r14, r15.
PERDE_VIDA:
    beq     r17, r0, ATUALIZA_VIDAS     # já zerado: não deixa ficar negativo
    subi    r17, r17, 1
    bne     r17, r0, ATUALIZA_VIDAS     # ainda restam vidas: só atualiza os LEDs
    movi    r23, PARADO                 # acabaram as vidas: fim de jogo

    # Fim de jogo: o alvo some dos displays.
    # Mesmo código de APAGA_ALVO, escrito aqui direto porque PERDE_VIDA não usa pilha
    # (um call sobrescreveria o ra, que precisa voltar para quem chamou COMPARA_ALVO).
    movia   r9, POS_ENDERECO            # tabela: posição -> endereço do byte do display
    add     r10, r21, r21               # r10 = pos*2
    add     r10, r10, r10               # r10 = pos*4
    add     r10, r10, r9
    ldw     r10, 0(r10)                 # endereço do byte do display onde está o alvo
    stb     r0, 0(r10)                  # apaga o alvo
    br      ATUALIZA_VIDAS              # apaga o último LED verde

/* ============================================================
 * Regra do unário, compartilhada por LEDR e LEDG.
 * Entrada: r14 = n (quantos LEDs acender), r15 = endereço da porta de LEDs.
 * Altera: r11 (máscara), r14.
 * ============================================================ */
ACENDE_N_LEDS:
    mov     r11, r0             # r11 = máscara dos LEDs, começa apagada
ACENDE_LEDS:                    # regra para mostrar n LEDs, usando máscara
    beq     r14, r0, FIM_ACENDE_LEDS # terminou os n LEDs?
    slli    r11, r11, 1         # r11 é máscara, ele shifta pra esquerda para abrir espaço para acender um led
    addi    r11, r11, 1         # acende o LED novo (bit 0)
    subi    r14, r14, 1         # n-- até chegar em 0
    br      ACENDE_LEDS
FIM_ACENDE_LEDS:
    stwio   r11, 0(r15)         # escreve a máscara na porta de LEDs
    ret
.end
