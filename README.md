# HexRush

Jogo de conversão binário → hexadecimal em assembly **Nios II**, feito para a placa **DE2** (DE2 Basic Computer) como projeto final da disciplina de Microprocessadores (2026).

Um número-alvo hexadecimal (0 a F) surge no display **HEX7** e anda em direção a **HEX1**. O jogador monta o mesmo valor em binário nas chaves **SW[17:14]**, que aparece em tempo real no display **HEX0**. Acertar antes que o alvo chegue rende pontos e deixa o jogo mais rápido; errar custa uma vida.

## Plano de Ação

- Módulo assembly para conectar os switches 17-14 ao display de 7 segmentos HEX0, mostrando o valor binário definido nos switches no display  
- Módulo assembly para implementar o “alvo”, como ele é gerado (escrever uma sequência prévia de números que serão o alvo?), o movimento do alvo do HEX7 até o HEX0  
- Implementar o próximo alvo nos LEDs vermelhos  
- Implementar um módulo para comparar o alvo com o HEX0  
- Implementar os botões de start/restart, pause/unpause e guess no KEY1,  KEY2 e KEY3 (o guess pode ser acionado tanto pelo KEY3 quanto pelo momento em que o alvo chega no display HEX1)  
- Implementar o sistema de vidas nos LEDs verdes e conectar com o gameplay (3 vidas?)  
- aumento da velocidade do alvo a cada rodada  
- Implementar o sistema de pontuação  
- Modularizar o código

## Como jogar

1. Carregue o programa na placa pelo Altera Monitor (veja [Como compilar e executar](#como-compilar-e-executar)) e abra o terminal do Monitor.
2. Aperte **KEY1** para começar. O primeiro alvo aparece em HEX7.
3. Ajuste **SW[17:14]** até HEX0 mostrar o mesmo dígito do alvo.
4. O chute é conferido quando o alvo chega em HEX1, ou antes, se você apertar **KEY3**.
5. A cada jogada o terminal mostra o resultado. Quando as vidas acabam, aparece a pontuação final e a sequência de alvos acertados. Aperte **KEY1** para jogar de novo.

### Controles e periféricos

| Periférico | Função |
|---|---|
| SW[17:14] | Chute do jogador, em binário (0000 a 1111) |
| HEX0 | Valor do chute, em hexadecimal |
| HEX7 → HEX1 | Caminho do alvo |
| LEDR[14:0] | Próximo alvo, em unário (o valor n acende n LEDs) |
| LEDG | Vidas restantes (começam com 3) |
| KEY1 | Iniciar / reiniciar a partida |
| KEY2 | Pausar / retomar (durante a pausa o alvo e HEX0 ficam congelados) |
| KEY3 | Chute antecipado (compara na hora e já traz o próximo alvo) |
| JTAG UART | Relatório de cada jogada no terminal do Altera Monitor |

### Regras

- **Acerto:** +10 pontos, e o alvo fica cerca de 10% mais rápido (até um limite mínimo de 0,15 s por display).
- **Erro:** perde uma vida. Sem vidas, a partida termina e o alvo some dos displays.
- Em ambos os casos, o próximo número da sequência entra em HEX7.
- O KEY3 é ignorado quando o alvo já está em HEX1, porque ele já foi conferido.

### Saída no terminal

```
=== NOVO JOGO ===
Rodada 5 | Alvo: C | Resposta: C | ACERTO | Pontos: 50
Rodada 6 | Alvo: 7 | Resposta: 3 | ERRO   | Vidas: 2
=== FIM DE JOGO === Pontuacao final: 80 | Sequencia de acertos: 4A9bC73
```

As letras **b** e **d** aparecem em minúsculas, como nos displays, para não se confundirem com 8 e 0.

## Organização do código

| Arquivo | Conteúdo |
|---|---|
| `main.s` | Tratador de exceção (`.org 0x20`), inicialização (`_start`) e laço de polling SW[17:14] → HEX0 |
| `constantes.s` | Endereços dos periféricos, períodos, pontuação, estados do jogo (incluído pelos outros arquivos) |
| `timer.s` | Interrupção do timer (movimento do alvo), aceleração e configuração do timer |
| `botoes.s` | Interrupção dos botões (KEY1, KEY2, KEY3) |
| `alvo.s` | Apagar e desenhar o alvo nos displays e passar para o próximo número |
| `jogo.s` | Comparação alvo × chute, pontuação e mensagem da jogada |
| `leds.s` | Próximo alvo nos LEDs vermelhos, vidas nos LEDs verdes e a rotina de unário |
| `uart.s` | Envio de caracteres, strings e números pela JTAG UART |
| `dados.s` | Tabelas (posições dos displays, sequência de alvos, códigos de 7 segmentos) e vetor de acertos |

O mapa completo de registradores está no cabeçalho de `main.s`.

## Como compilar e executar

1. Crie um projeto no **Altera Monitor Program** para o sistema **DE2 Basic Computer**, com programa do tipo *Assembly*.
2. Adicione todos os arquivos `.s`, com **`main.s` como o primeiro da lista**. O tratador de exceção usa `.org 0x20` e só fica no endereço correto se este arquivo for ligado primeiro.
3. Mantenha todos os arquivos na mesma pasta, para o `.include "constantes.s"` funcionar.
4. Compile, carregue na placa e execute. Deixe o terminal do Monitor aberto: as mensagens são enviadas por polling dentro da interrupção, e com o terminal fechado a fila da UART enche e o jogo trava.

Os ajustes do jogo (período inicial, período mínimo, pontos por acerto, número de vidas) ficam todos em `constantes.s`.

## Decisões de implementação

- **Sequência fixa de alvos:** os 16 dígitos de 0 a F, sem repetição e em ordem embaralhada, percorridos de forma circular. Facilita depurar e reproduzir partidas.
- **HEX0 por polling:** o laço principal só lê os switches e atualiza HEX0, então a resposta às chaves é imediata.
- **Timer e botões por interrupção:** o alvo anda no ritmo do Interval Timer (IRQ0), sem laços de espera. Os botões (IRQ1) mudam o estado do jogo sem interromper um passo do alvo no meio.
- **Escrita byte a byte nos displays (`stb`):** cada parte do jogo escreve só o byte do seu display, então o alvo e o chute não se apagam.
- **Aceleração sem divisão:** o período cai `p/16 + p/32` (9,375%) a cada acerto, usando só deslocamentos.
- **Conversão para decimal sem divisão:** feita por subtrações sucessivas de potências de 10.
