# Céu de Verão: shader para Horizon

Shader leve no estilo anime / pixel art, pensado para notebook com i3, vídeo integrado e 6 GB de RAM.

![Prévia do céu ao longo do dia](previa.png)

A imagem mostra só o céu, renderizado fora do jogo com o mesmo código.

## Instalação

1. Baixe `ceu_de_verao-1.7.0.hshader`.
2. No jogo: **Opções > Vídeo > Shaders > Shader Packs > Open Pack Folder**.
3. Coloque o arquivo nessa pasta e clique em **Céu de Verão (Horizon)**.

Precisa de uma versão do Horizon com Shader API 0.2.

## Ajustes para PC fraco

| Ajuste | Valor sugerido |
| --- | --- |
| Distância de renderização | 6 a 8 |
| Distância de simulação | 5 |
| Anti-aliasing | TAA |
| Upscaling | Quality (ou Balanced se travar) |
| Sombras do sol | Ligado; desligue se travar |
| Nitidez / alcance das sombras | 768 / 32 |
| Alcance das nuvens | Baixo |
| Quantidade de nuvens | 0 se ainda faltar FPS |
| Sombra das nuvens no chão | 0 se ainda faltar FPS |

Aplique o preset de desempenho antes, se usar, porque ele desliga TAA e upscaling.

## Por que é leve

- Sem passes de pós-processamento, então o TAA e o upscaling do jogo continuam funcionando.
- Céu desenhado em metade da resolução.
- Desenho das nuvens pré-calculado em `mapa_nuvens.png`.
- Névoa, luz colorida e sombras só são calculadas nos pontos onde fazem diferença.
- Sombras de alcance curto por padrão, com opção de desligar.
- Não usa os dados de sombreamento por face, que gastam mais memória.

## Nuvens e luz

- Nuvens volumétricas em blocos, que se movem, mudam com a chuva e fazem sombra no chão.
- Tochas, lava, fogo das almas, redstone e portais iluminam com a própria cor, e as chamas tremulam.
- Para a luz de itens na mão ou no chão, ligue **Dynamic Lights** nas opções de vídeo do Horizon.
- Raios clareiam os arredores e a imagem se adapta em cavernas.

## Sombras, cores e mundo

- Sombras do sol suaves e inclinadas, que acompanham o dia e o balanço das folhas.
- O sol pega a cor do vidro colorido e da água que atravessa.
- Blocos luminosos brilham na própria cor.
- Folhas e plantas balançam ao vento, a água ondula e o chão fica molhado na chuva.
- Visão humana: cores somem no escuro, a periferia perde cor, o sol ofusca e a tela reage a dano, pouca vida e corrida.

## Céu, vento, água e chuva

- O céu muda hora a hora: hora azul, amanhecer rosado, manhã, meio-dia, hora dourada, pôr do sol e noite.
- Estrelas com Via Láctea e constelações próprias (Creeper, Espada, Picareta, Dragão, Galinha, Lobo, Coroa e Barco),
  que giram durante a noite.
- Estrelas cadentes e, em média, 1 noite de chuva de meteoros a cada 12. Para ver na hora, ligue
  **Testar chuva de meteoros**.
- Rajadas de vento que passam pelo céu e pelo capim.
- Espuma e ondinhas na água rasa, pingos de chuva na água e no chão, chuva em fios finos.

## Atmosfera de cada bioma

A névoa, o tom do céu e as partículas mudam com o bioma, em transição de alguns segundos.

| Bioma | Névoa | Partículas |
| --- | --- | --- |
| Planícies | Bem leve, mais forte de manhã | |
| Floresta, bétulas, bambuzal | Verde ou dourada, com névoa da manhã | Folhas |
| Taiga e taiga antiga | Azul-acinzentada, fechada na antiga | |
| Floresta escura e jardim pálido | Cinza e densa | Pontos pálidos |
| Pântano e mangue | Densa e esverdeada | Vagalumes |
| Selva | Úmida | Vagalumes |
| Deserto, badlands, savana | Poeira quente | Areia no deserto e na savana ventosa |
| Neve e picos | Branca azulada, com aurora à noite | Neve cintilante |
| Oceanos, praia, rio | Azul; o rio enevoa de manhã | |
| Montanhas ventosas | Cinza fria | |
| Cerejeiras, campos floridos | Rosada ou clara | Pétalas |
| Cogumelos | Lilás | Esporos |
| Cavernas (pingentes, exuberantes, deep dark, enxofre) | Própria de cada uma | Gotas, vagalumes, almas, pó amarelo |
| Nether (5 biomas) e End | Própria de cada um | Brasas, esporos, almas, cinzas |

## Cavernas, oceano e outono

- A névoa só esconde o limite do mundo gerado; perto de você nada é encoberto.
- Cavernas em sombra fria com poeira no ar. Na cidade ancestral (deep dark) o sculk pulsa, há almas flutuando e uma
  batida escura nas bordas da tela.
- Dentro d'água: rede de luz no fundo, fachos vindos de cima e plâncton. Na superfície do mar aberto, cristas de espuma.
- Dappled Forest: céu âmbar e folhas vermelhas, laranjas e amarelas caindo.

## Interface

O shader não muda menus; isso é feito pelo pacote de texturas `ceu_de_verao_interface.zip`, que redesenha o
inventário, baús, bancada, fornalhas, as demais estações e a barra de itens.

1. Coloque o zip na pasta `resourcepacks`.
2. No jogo, vá em **Opções > Pacotes de recursos** e ative.

![Prévia da interface](previa_interface.png)

Para gerar de novo: `cd ui && python3 gerar.py` (precisa do Pillow).

## Janelas acesas

Use vidro (de preferência tingido de amarelo, laranja ou branco) com uma fonte de luz atrás.

## Editar

Os arquivos estão em `ceu_de_verao/`. O jogo recarrega o shader ao salvar. Para verificar e empacotar, dentro do
repositório do Horizon:

```sh
cargo run -p horizon-shader-api --bin horizon-shader -- check caminho/ceu_de_verao
cargo run -p horizon-shader-api --bin horizon-shader -- pack caminho/ceu_de_verao
```
