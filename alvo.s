/* alvo.s - alvo nos displays HEX7..HEX1
 *   PROXIMO_ALVO  passa para o próximo número da sequência (surge em HEX7)
 *   APAGA_ALVO    apaga o display da posição r21
 *   DESENHA_ALVO  desenha o alvo r22 na posição r21
 */
.include "constantes.s"

.global PROXIMO_ALVO
.global APAGA_ALVO
.global DESENHA_ALVO

/* ============================================================
 * Passa para o próximo número da sequência: apaga o alvo atual, avança o índice,
 * faz o novo alvo surgir em HEX7 e atualiza o "próximo" nos LEDs vermelhos.
 * Chama outras sub-rotinas, então salva o ra na pilha.
 * ============================================================ */
PROXIMO_ALVO:
    subi    sp, sp, 4
    stw     ra, 0(sp)           # salva ra

    call    APAGA_ALVO          # tira o alvo atual da tela
    addi    r20, r20, 1         # próximo número da sequência
    andi    r20, r20, 0xF       # sequência tem 16 posições (volta ao início)
    movia   r12, sequence
    add     r12, r12, r20
    ldb     r22, 0(r12)         # r22 = novo alvo
    movi    r21, 7              # novo alvo surge em HEX7
    call    ATUALIZA_PROXIMO    # LEDR passa a mostrar o novo "próximo"
    call    DESENHA_ALVO        # desenha o novo alvo em HEX7

    ldw     ra, 0(sp)           # restaura ra
    addi    sp, sp, 4
    ret

/* ============================================================
 * Sub-rotinas do alvo (folhas: não chamam outras). Usam r9, r10, r12.
 * Posição r21 -> endereço do byte do display pela tabela POS_ENDERECO (índice*4, como no sort.s).
 * ============================================================ */

# Apaga o display onde está o alvo (posição r21)
APAGA_ALVO:
    movia   r9, POS_ENDERECO    # tabela: posição -> endereço do byte do display
    add     r10, r21, r21       # r10 = pos*2
    add     r10, r10, r10       # r10 = pos*4 (cada entrada tem 4 bytes)
    add     r10, r10, r9
    ldw     r10, 0(r10)         # r10 = endereço do byte do display da posição atual
    stb     r0, 0(r10)          # apaga esse display
    ret

# Desenha o alvo r22 na posição r21
DESENHA_ALVO:
    movia   r9, POS_ENDERECO
    add     r10, r21, r21
    add     r10, r10, r10
    add     r10, r10, r9
    ldw     r10, 0(r10)         # endereço do byte do display da posição
    movia   r12, vector
    add     r12, r12, r22
    ldb     r12, 0(r12)         # código 7 segmentos do alvo
    stb     r12, 0(r10)
    ret
.end
