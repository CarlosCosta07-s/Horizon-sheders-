# Céu de Verão: shader para Horizon

Shader leve no estilo anime / pixel art, pensado para notebook com i3, vídeo integrado e 6 GB de RAM.

![Prévia do céu](previa.png)

A imagem mostra só o céu, renderizado fora do jogo com o mesmo código.

## Novidades da 3.0

- **Luz no estilo vibrante:** reflexo do sol em blocos, metais e polidos refletindo o céu, fachos de sol, de luar e
  debaixo d'água, halos coloridos em volta de tochas, lava e portais.
- **Mobs:** sombra suave, sombra de nuvem, contorno de luz (sol, tocha, lava, portal), molhado na chuva, olhos que
  saltam no escuro.
- **Sol e lua próprios:** sol quadrado que muda de cor com a altura; lua com crateras e as 8 fases.
- **Céu vivo:** nuvens que se formam e se desfazem, dias mais limpos e dias mais carregados, pássaros e arco-íris
  depois da chuva.
- **Nether:** luz da lava vinda de baixo, cor própria por bioma, fumaça em movimento e lava viva.
- **End:** luz violeta e turquesa, brilho do vazio, o clarão do End iluminando o mundo e um céu de nebulosa (no
  pacote de interface).
- **Visão sem enjoo:** saíram os pulsos de tela e o efeito de corrida; nada de desfoque ou distorção.

## Instalação

1. Baixe `ceu_de_verao-3.1.0.hshader`.
2. No jogo: **Opções > Vídeo > Shaders > Shader Packs > Open Pack Folder**.
3. Coloque o arquivo nessa pasta e clique em **Céu de Verão (Horizon)**.

Precisa de uma versão do Horizon com Shader API 0.2.

## Desempenho (i3, vídeo integrado, 7 a 8 GB de RAM)

No shader, escolha o perfil em **Desempenho**:

| Perfil | Para quê | O que muda |
| --- | --- | --- |
| Leve | Quando falta FPS | Sombra simples, sem luz volumétrica, halos, reflexos, sombra de nuvem e partículas; céu sem véu, pássaros e meteoros |
| **Equilibrado** (padrão) | Ponto de partida | Reflexo só em metais e polidos, halos com metade das amostras, fachos só olhando para o lado do sol |
| Bonito | Se sobrar FPS | Tudo ligado, incluindo a cor do sol pelo vidro e o reflexo em todos os blocos |

Nas opções do jogo, que pesam mais que o shader:

| Ajuste | Valor para começar |
| --- | --- |
| Distância de renderização | 8 (6 se travar) |
| Distância de simulação | 5 |
| Anti-aliasing | TAA |
| Upscaling | Balanced (Quality se sobrar) |
| Shadow Cache (na tela de Shader Packs) | Ligado (só ajuda com você parado) |
| Preset de desempenho do jogo | Aplique antes, porque ele desliga TAA e upscaling |

Se ainda travar, nesta ordem: perfil **Leve**, distância 6, desligar **Sombras do sol**.
Para ver o custo real de cada parte, abra o F3 no jogo.

## Por que é leve

- Sem passes de pós-processamento, então o TAA e o upscaling do jogo continuam funcionando.
- Céu em metade da resolução; o que fica atrás de nuvem ou bem abaixo do horizonte não é calculado.
- Sombras com mapa de 768 e alcance de 32 blocos por padrão.
- Névoa, luz colorida e sombras só são calculadas nos pontos onde fazem diferença.
- Desenho das nuvens pré-calculado em `mapa_nuvens.png`.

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
- Visão humana: cores somem no escuro, a periferia perde cor, o sol ofusca e a tela reage de leve a dano e pouca vida.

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
  borda escura na tela.
- Dentro d'água: rede de luz no fundo, fachos vindos de cima e plâncton. Na superfície do mar aberto, cristas de espuma.
- Dappled Forest: céu âmbar e folhas vermelhas, laranjas e amarelas caindo.

## Interface "Janela de Verão"

O shader não muda menus; isso é feito pelo pacote de texturas `ceu_de_verao_interface.zip`. Ele redesenha o
inventário, baús, shulkers, bancada, fornalhas, todas as estações, aldeão, farol, cavalo, o inventário criativo,
o livro de receitas, botões, caixas de dica e a barra de itens. Também traz o céu do End.

1. Coloque o zip na pasta `resourcepacks`.
2. No jogo, vá em **Opções > Pacotes de recursos**, desative a interface antiga e ative esta.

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
