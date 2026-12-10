/* constantes.s - constantes do HexRush (endereços, períodos, pontos, estados)
 * Incluído no começo de todos os outros arquivos com  .include "constantes.s"
 * O .ifndef evita definir tudo duas vezes (mesma ideia do nios_macros.s).
 * Não tem código: só .equ. Os ajustes do jogo ficam todos aqui.
 */
.ifndef _constantes_hexrush_
.equ _constantes_hexrush_, 1

.equ HEX3_HEX0, 0x10000020      # um byte por display: byte 0 = HEX0, 1 = HEX1, 2 = HEX2, 3 = HEX3
.equ HEX7_HEX4, 0x10000030      # byte 0 = HEX4, ..., byte 3 = HEX7
.equ SWITCHES,  0x10000040
.equ LEDR,      0x10000000      # LEDR[17:0]
.equ LEDG,      0x10000010      # LEDG[7:0]
.equ KEYS_MASK, 0x10000058      # máscara de interrupção dos pushbuttons
.equ KEYS_EDGE, 0x1000005C      # edge capture dos pushbuttons
.equ TIMER,     0x10002000
.equ UART,      0x10001000      # JTAG UART: +0 data, +4 control (WSPACE nos bits 31..16)
.equ STACK,     0x10000
.equ PERIODO,   100000000        # período inicial: 100.000.000 ciclos de 50 MHz = 2 s
.equ PERIODO_MIN, 7500000       # limite mínimo: 7.500.000 ciclos = 0,15 s (o jogo não fica impossível)
.equ PONTOS_ACERTO, 10          # pontos ganhos por acerto
.equ MAX_ACERTOS,   100         # tamanho do vetor ACERTOS (acertos além disso não entram na sequência)

.equ PARADO,    0
.equ RODANDO,   1
.equ PAUSADO,   2
.equ VIDAS_INICIAIS, 3

.endif
.end
