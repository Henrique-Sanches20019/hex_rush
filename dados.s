/* dados.s - tabelas do jogo usadas por vários arquivos
 * As palavras ficam primeiro para o ldw cair em endereço alinhado.
 */
.include "constantes.s"

.global POS_ENDERECO
.global sequence
.global vector
.global ACERTOS

# posição (0..7) -> endereço do byte do display correspondente (HEX0..HEX7)
POS_ENDERECO:
    .word 0x10000020, 0x10000021, 0x10000022, 0x10000023   # HEX0, HEX1, HEX2, HEX3
    .word 0x10000030, 0x10000031, 0x10000032, 0x10000033   # HEX4, HEX5, HEX6, HEX7

# sequência fixa de alvos (16 números, circular)
sequence:
    .byte 0xC, 0x3, 0xA, 0x7, 0xF, 0x1, 0x9, 0x5
    .byte 0xB, 0x2, 0xE, 0x6, 0x0, 0xD, 0x4, 0x8

# lookup table: dígito hexadecimal -> código 7 segmentos (Tabela 2 do enunciado)
vector:
    .byte 0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07   # 0-7
    .byte 0x7F, 0x6F, 0x77, 0x7C, 0x39, 0x5E, 0x79, 0x71   # 8-9, A, b, C, d, E, F

# alvos acertados na partida, em ordem (1 byte cada)
ACERTOS:        .skip MAX_ACERTOS
.end
