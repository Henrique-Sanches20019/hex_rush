/* timer.s - MÓDULO 2 (movimento do alvo) e MÓDULO 7 (velocidade)
 *   EXT_IRQ0        chamada pelo tratador a cada período do timer (IRQ0)
 *   ACELERA         diminui o período ~10% a cada acerto (chamada por jogo.s)
 *   CONFIGURA_TIMER carrega r18 no timer e reinicia a contagem
 */
.include "constantes.s"

.global EXT_IRQ0
.global ACELERA
.global CONFIGURA_TIMER

/* ============================================================
 * MÓDULO 2 - Alvo (chamado a cada período pela interrupção do timer)
 * Apaga o alvo da posição atual, calcula a nova posição e desenha o alvo nela.
 * Só anda se o jogo estiver RODANDO; em PARADO ou PAUSADO apenas limpa o aviso do timer.
 * Como chama outras sub-rotinas (call sobrescreve ra, e o ra daqui é o retorno
 * para o tratador), o ra é salvo na pilha no início e restaurado no fim.
 * ============================================================ */
EXT_IRQ0:
    subi    sp, sp, 4
    stw     ra, 0(sp)           # salva ra

    movia   et, TIMER
    stwio   r0, 0(et)           # limpa o bit TO (reset da interrupção, como no lab5)

    movi    r8, RODANDO
    bne     r23, r8, FIM_IRQ0   # parado ou pausado: ignora o tick

    movi    r11, 1
    beq     r21, r11, PROXIMO   # alvo estava em HEX1: já foi comparado quando chegou, agora entra o próximo

    # --- o alvo anda uma posição para a direita ---
    call    APAGA_ALVO          # apaga o alvo da posição atual
    subi    r21, r21, 1         # pos--
    call    DESENHA_ALVO        # desenha o alvo na nova posição

    movi    r11, 1
    bne     r21, r11, FIM_IRQ0  # ainda não chegou em HEX1
    call    COMPARA_ALVO        # chegou em HEX1: chute automático (acerto ou perde vida)
    br      FIM_IRQ0

PROXIMO:
    call    PROXIMO_ALVO        # próximo número da sequência surge em HEX7

FIM_IRQ0:
    ldw     ra, 0(sp)           # restaura ra
    addi    sp, sp, 4
    ret

/* ============================================================
 * Aumento de velocidade: diminui o período em ~10% a cada acerto, até PERIODO_MIN.
 * Como os labs não usam divisão, os 10% são feitos com deslocamentos:
 *   período/16 + período/32 = 6,25% + 3,125% = 9,375% (aprox. 10%)
 * Entrada/saída: r18 = período. Altera: r8, r9, r10.
 * ============================================================ */
ACELERA:
    srli    r8, r18, 4          # r8 = período/16
    srli    r9, r18, 5          # r9 = período/32
    sub     r18, r18, r8        # período -= período/16
    sub     r18, r18, r9        # período -= período/32
    movia   r8, PERIODO_MIN
    bge     r18, r8, CONFIGURA_TIMER    # ainda acima do mínimo: usa o novo período
    mov     r18, r8                     # passou do mínimo: trava no mínimo
    br      CONFIGURA_TIMER             # o ret de lá volta para quem chamou COMPARA_ALVO

/* ============================================================
 * Carrega r18 no timer e (re)inicia a contagem (mesma configuração do lab5).
 * Escrever em periodl/periodh para o contador, por isso o START é escrito de novo
 * logo depois. Folha: não chama outras. Altera: r9, r10.
 * ============================================================ */
CONFIGURA_TIMER:
    movia   r9, TIMER
    andi    r10, r18, 0xFFFF    # parte baixa
    stwio   r10, 8(r9)
    srli    r10, r18, 16        # parte alta
    stwio   r10, 12(r9)
    movi    r10, 7              # ITO, CONT, START
    stwio   r10, 4(r9)
    ret
.end
