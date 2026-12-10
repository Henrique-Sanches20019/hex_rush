/* uart.s - MÓDULO 8: saída no terminal (JTAG UART), por polling como no lab6
 *   ENVIA_CHAR, ENVIA_STRING, ENVIA_HEXDIGITO, ENVIA_DECIMAL
 * As mensagens e tabelas usadas só pela UART ficam neste arquivo.
 */
.include "constantes.s"

.global ENVIA_CHAR
.global ENVIA_STRING
.global ENVIA_HEXDIGITO
.global ENVIA_DECIMAL
.global MSG_INICIO
.global MSG_RODADA
.global MSG_ALVO
.global MSG_RESPOSTA
.global MSG_ACERTO
.global MSG_ERRO
.global MSG_FIM_JOGO
.global MSG_SEQUENCIA
.global MSG_FIM_LINHA

# Envia um caractere. Entrada: r12 = caractere (ASCII). Altera: r8, r9. Folha.
ENVIA_CHAR:
    movia   r8, UART
ESPERA_ESPACO:
    ldwio   r9, 4(r8)           # registrador de controle
    andhi   r9, r9, 0xFFFF      # WSPACE (bits 31..16): espaço livre na fila de escrita
    beq     r9, r0, ESPERA_ESPACO
    stwio   r12, 0(r8)          # escreve o caractere
    ret

# Envia uma string terminada em 0. Entrada: r11 = endereço. Altera: r8, r9, r11, r12.
ENVIA_STRING:
    subi    sp, sp, 4
    stw     ra, 0(sp)
LACO_STRING:
    ldb     r12, 0(r11)         # próximo caractere
    beq     r12, r0, FIM_STRING # 0 marca o fim da string
    call    ENVIA_CHAR
    addi    r11, r11, 1
    br      LACO_STRING
FIM_STRING:
    ldw     ra, 0(sp)
    addi    sp, sp, 4
    ret

# Envia um dígito hexadecimal. Entrada: r10 = 0..F. Altera: r8, r9, r12.
# Usa a tabela HEX_ASCII, que escreve b e d em minúsculas, como nos displays.
# Termina com desvio direto para ENVIA_CHAR, cujo ret volta para quem chamou.
ENVIA_HEXDIGITO:
    movia   r9, HEX_ASCII
    add     r9, r9, r10         # endereço de HEX_ASCII[valor]
    ldb     r12, 0(r9)          # r12 = caractere
    br      ENVIA_CHAR

# Envia um número em decimal (0..99999). Entrada: r10. Altera: r8-r12, r14, r15.
# Sem divisão: para cada potência de 10 da tabela DIVISORES, subtrai enquanto
# couber; o número de subtrações é o dígito. Zeros à esquerda não são impressos.
ENVIA_DECIMAL:
    subi    sp, sp, 4
    stw     ra, 0(sp)
    movia   r14, DIVISORES      # r14 percorre a tabela
    mov     r11, r0             # r11 = 0: nenhum dígito impresso ainda
PROX_DIVISOR:
    ldw     r15, 0(r14)         # r15 = divisor atual (10000, 1000, ..., 1)
    beq     r15, r0, FIM_DECIMAL    # 0 marca o fim da tabela
    movi    r12, 0x30           # r12 = dígito em ASCII, começa em '0'
CONTA_DIGITO:
    blt     r10, r15, DIGITO_PRONTO # não cabe mais uma vez
    sub     r10, r10, r15
    addi    r12, r12, 1         # dígito++
    br      CONTA_DIGITO
DIGITO_PRONTO:
    bne     r11, r0, IMPRIME_DIGITO # já imprimiu algum dígito: imprime todos (inclusive zeros)
    movi    r8, 0x30
    bne     r12, r8, IMPRIME_DIGITO # primeiro dígito diferente de '0'
    movi    r8, 1
    bne     r15, r8, PULA_DIGITO    # zero à esquerda: pula (mas o das unidades sempre sai)
IMPRIME_DIGITO:
    movi    r11, 1
    call    ENVIA_CHAR          # altera só r8, r9
PULA_DIGITO:
    addi    r14, r14, 4         # próximo divisor (cada entrada tem 4 bytes)
    br      PROX_DIVISOR
FIM_DECIMAL:
    ldw     ra, 0(sp)
    addi    sp, sp, 4
    ret

/* ---------- Dados da UART. A tabela de palavras fica primeiro para o ldw cair em endereço alinhado. ---------- */

# potências de 10 usadas por ENVIA_DECIMAL (0 marca o fim)
DIVISORES:
    .word 10000, 1000, 100, 10, 1, 0

# mensagens do terminal (terminadas em 0)
MSG_INICIO:     .asciz "\n<==-- HexRush VI Redux --==>\n=== NOVO JOGO ===\n"
MSG_RODADA:     .asciz "Rodada "
MSG_ALVO:       .asciz " | Alvo: "
MSG_RESPOSTA:   .asciz " | Resposta: "
MSG_ACERTO:     .asciz " | ACERTO | Pontos: "
MSG_ERRO:       .asciz " | ERRO   | Vidas: "
MSG_FIM_JOGO:   .asciz "=== FIM DE JOGO === Pontuacao final: "
MSG_SEQUENCIA:  .asciz " | Sequencia de acertos: "
MSG_FIM_LINHA:  .asciz "\n"

# dígito (0..F) -> caractere no terminal
HEX_ASCII:      .ascii "0123456789AbCdEF"
.end
