/* jogo.s - MÓDULO 6 (match) e MÓDULO 8 (pontuação)
 *   COMPARA_ALVO  compara o alvo com SW[17:14], pontua ou tira vida e imprime a jogada
 */
.include "constantes.s"

.global COMPARA_ALVO

/* ============================================================
 * MÓDULO 6 - Match entre o alvo e o chute (+ MÓDULO 8, pontuação e UART)
 * Compara r22 (alvo) com SW[17:14] (o mesmo valor mostrado em HEX0) e imprime a jogada.
 *   Acertou: +PONTOS_ACERTO pontos e o alvo fica mais rápido (ACELERA).
 *   Errou:   perde uma vida (PERDE_VIDA, que pode terminar o jogo).
 * Chama várias sub-rotinas, então salva o ra na pilha. O chute também vai para a
 * pilha, porque as rotinas da UART usam todos os temporários (r8-r12, r14, r15).
 * Não usa r13: o tratador de exceção precisa dele intacto ao voltar de EXT_IRQ0.
 * ============================================================ */
COMPARA_ALVO:
    subi    sp, sp, 8
    stw     ra, 0(sp)           # salva ra
    movia   r8, SWITCHES
    ldwio   r9, 0(r8)           # lê os switches
    srli    r9, r9, 14          # SW[17:14] -> bits 3..0
    andi    r9, r9, 0xF         # r9 = chute do jogador
    stw     r9, 4(sp)           # guarda o chute

    addi    r3, r3, 1           # mais uma rodada

    # --- "Rodada N | Alvo: X | Resposta: Y" ---
    movia   r11, MSG_RODADA
    call    ENVIA_STRING
    mov     r10, r3
    call    ENVIA_DECIMAL
    movia   r11, MSG_ALVO
    call    ENVIA_STRING
    mov     r10, r22
    call    ENVIA_HEXDIGITO
    movia   r11, MSG_RESPOSTA
    call    ENVIA_STRING
    ldw     r10, 4(sp)
    call    ENVIA_HEXDIGITO

    ldw     r9, 4(sp)           # recupera o chute
    bne     r9, r22, ERROU      # chute == alvo?

    # --- acertou: pontua, imprime e acelera ---
    addi    r19, r19, PONTOS_ACERTO

    # guarda o alvo acertado no vetor ACERTOS (para a mensagem de fim de jogo)
    movi    r8, MAX_ACERTOS
    bge     r2, r8, VETOR_CHEIO # vetor cheio: não guarda mais
    movia   r8, ACERTOS
    add     r8, r8, r2          # endereço de ACERTOS[r2] (1 byte por acerto)
    stb     r22, 0(r8)          # ACERTOS[r2] = alvo
    addi    r2, r2, 1
VETOR_CHEIO:
    movia   r11, MSG_ACERTO     # " | ACERTO | Pontos: "
    call    ENVIA_STRING
    mov     r10, r19
    call    ENVIA_DECIMAL
    movia   r11, MSG_FIM_LINHA
    call    ENVIA_STRING
    call    ACELERA             # diminui o período do alvo
    br      FIM_COMPARA

ERROU:
    call    PERDE_VIDA          # tira a vida antes de imprimir, para mostrar as que sobraram
    movia   r11, MSG_ERRO       # " | ERRO   | Vidas: "
    call    ENVIA_STRING
    mov     r10, r17
    call    ENVIA_DECIMAL
    movia   r11, MSG_FIM_LINHA
    call    ENVIA_STRING

    movi    r8, RODANDO
    beq     r23, r8, FIM_COMPARA    # ainda tem vidas: segue o jogo
    movia   r11, MSG_FIM_JOGO       # acabaram as vidas: pontuação final
    call    ENVIA_STRING
    mov     r10, r19
    call    ENVIA_DECIMAL

    # " | Sequencia: " seguido dos alvos acertados, em ordem
    movia   r11, MSG_SEQUENCIA
    call    ENVIA_STRING
    movia   r14, ACERTOS        # r14 percorre o vetor
    mov     r15, r2             # r15 = quantos faltam imprimir
LACO_SEQUENCIA:
    beq     r15, r0, FIM_SEQUENCIA
    ldb     r10, 0(r14)         # r10 = alvo acertado
    call    ENVIA_HEXDIGITO     # altera só r8, r9, r12
    addi    r14, r14, 1
    subi    r15, r15, 1
    br      LACO_SEQUENCIA
FIM_SEQUENCIA:
    movia   r11, MSG_FIM_LINHA
    call    ENVIA_STRING

FIM_COMPARA:
    ldw     ra, 0(sp)           # restaura ra
    addi    sp, sp, 8
    ret
.end
