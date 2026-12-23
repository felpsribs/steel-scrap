# Ferro Velho · Doca 09

[Comparar conceito e jogo](Revisao/Comparacao.html) · [Ver com a interface](Revisao/Jogo.jpg) · [Ver o pátio inteiro](Revisao/Panorama.jpg)

![Chegada em uma sessão do Roblox Studio](Revisao/Chegada.jpg)

Abra [Steel Scrap.rbxl](../../Steel%20Scrap.rbxl) no Studio. Use **F5** e depois **Jogar** ou **Enter**. A câmera de chegada usa 43° de campo de visão vertical. O campo de visão e a altura voltam gradualmente aos valores de exploração ao percorrer os primeiros 13 studs. O avatar e a distribuição dos depósitos podem variar entre partidas.

O editor mostra uma prévia parcial com outro robô e uma entrada provisória. O cliente substitui os dois quando termina de montar as malhas. A captura acima foi feita no cliente com a interface oculta para inspeção. O jogo mantém os comandos e a interface.

## O que mudou nas rodadas de inspeção

| Vista | Decisão visual |
| --- | --- |
| [Conceito fornecido](Revisao/Conceito.png) e [versão anterior](Revisao/Anterior.png) | Aumentei a presença do robô, aproximei a entrada da oficina do plano da mesa e retirei o azul vivo do céu. |
| [Primeira rodada](Revisao/Rodada1.jpg) | O piso estava claro e regular demais. Incorporei terra, desgaste, trilhos, chapas e sombras de contato sob os apoios da máquina. |
| [Segunda rodada](Revisao/Rodada2.jpg) | Ajustei a distância da câmera e a neblina. As peças claras ainda se confundiam. Incorporei os mapas de cor e o acabamento metálico da cabeça. |
| [Chegada](Revisao/Chegada.jpg) e [partida](Revisao/Jogo.jpg) | O capacete inclinado, o antebraço no chão, a mão no joelho e a abertura ciano ficam visíveis na entrada. Os depósitos continuam destacados para orientar a coleta. |

O conceito é mais panorâmico. A janela do Studio mostra mais chão e menos das laterais. As pilhas têm intervalos maiores para a circulação do avatar, os lacres de coleta são mais brilhantes e há repetição de algumas carcaças. O portal fica mais frontal e iluminado do que na referência. A comparação preserva o formato original das imagens.

## Modelos e materiais

| Arquivo ou origem | Conteúdo no jogo |
| --- | --- |
| [QuebraMar.glb](Fundicao/QuebraMar.glb) · [detalhe](Revisao/QuebraMar.jpg) | 23.412 triângulos em duas malhas. Capacete, tórax inclinado, proteção segmentada, juntas, dedos, joelho e pé em apoio. |
| [Oficina.glb](Fundicao/Oficina.glb) · [detalhe](Revisao/Oficina.jpg) | 9.676 triângulos. Vão chanfrado, paredes internas, nervuras, tubulação, grelhas e cabos. As luzes, os efeitos e o gatilho de viagem ficam no place. |
| [Desmonte.glb](Fundicao/Desmonte.glb) · [pilha oeste](Revisao/Turbinas.jpg) | Redutor dentado, cilindro hidráulico, chicote rompido, coletor, couraça deformada e inversor, separados para inspeção. |
| [Compressor.glb](Fundicao/Compressor.glb) · [atrás da oficina](Revisao/Compressor.jpg) | Carcaça com 6.288 triângulos. Duas instâncias de Redutor giram sobre os mancais, com a fase ajustada para o encaixe dos dentes. |
| [Cargo.glb](Fundicao/Cargo.glb) · RoDesigner | Modelo de catálogo Cargo Mech. O GLB original contém 16 malhas e 26.884 triângulos. Reaproveitei cabine, garra, canela, antebraço, ombro, pé e bacia. |
| [Biblioteca do Studio](../../src/ServerScriptService/Yard.luau) · [pilha leste](Revisao/Carcacas.jpg) | Oito malhas geradas no Roblox Studio e referenciadas por ID. Cabeça, mão, braço, tórax, motor, estrutura interna e dois robôs ao fundo. Os originais ficam em ServerStorage/PecasFundidas. |

A compra do GLB consumiu os **20 créditos autorizados**. A geração sob encomenda do RoDesigner exigia 120 créditos, acima dos 100 disponíveis no início. A modelagem do robô central, da oficina e das peças de desmonte está em [Metalurgia.py](../../Ferramentas/Metalurgia.py). O código cria superfícies trianguladas a partir de perfis, trajetórias e coordenadas de textura. O pátio mantém colisores simples e elementos convencionais do Studio nos trilhos, galpões, guindastes, luzes e efeitos.

Os atlas de aço pintado, solo e cargueiro usam cor, normal, rugosidade e metalicidade. O crânio usa cor, rugosidade e metalicidade extraídas no Studio. As demais peças geradas no Studio usam mapas de cor. Os arquivos compactados ficam em [Fundicao](Fundicao) e no próprio place. As versões de jogo usam até 512 × 512 para a cor e 256 × 256 para os mapas auxiliares. O cliente compartilha as malhas e os materiais, reduz sombras distantes e oculta pequenas peças fora do alcance visual.

## Jogabilidade e validação

A entrada da oficina fica à direita da mesa, em (35, 0, −13), com rotação de −19°. O portal usa a mesma interação por proximidade. Na terceira rodada, testei [escavação](Revisao/Escavacao.jpg), [entrada](Revisao/Travessia.jpg) e [volta](Revisao/Volta.jpg) no cliente. A bolsa manteve a coleta de 1/32. Os ajustes seguintes alteraram materiais e a distância de exibição dos detalhes.

As [18 suítes locais](../../Resultados.txt) passaram, incluindo acesso aos 20 depósitos na grade de navegação, colisões, câmera, escavação com as cinco pás, oficina e combate. A verificação de serialização conferiu 48 scripts. No cliente de teste, as 21 malhas locais somaram 69.834 triângulos únicos e 546 instâncias. As oito malhas do Studio somaram 382 instâncias. Essas contagens não medem a taxa de quadros.

### Limites observados

- No place local, o serviço de permissões retornou `PLACE_NOT_PUBLISHED`. A experiência continua sem publicação. Os GLBs locais entram no jogo por meio de `EditableMesh` e `EditableImage`. As oito malhas por ID dependem do acesso ao Roblox.
- O Studio registrou HTTP 429 em envios automáticos de `TexturePack`. O cliente carregou as cores incorporadas e confirmou a presença de `SurfaceAppearance` nas malhas mecânicas. A mesa e o céu usam outros acabamentos. A presença dos objetos não garante todos os canais PBR em cada dispositivo.
- A prévia permanece caso a montagem da oficina ou do robô falhe por falta de memória ou de acesso às APIs. A confirmação em servidores publicados, com vários jogadores e em celulares físicos continua pendente.

## Manutenção

Para rodar o jogo, basta o place e o acesso do Studio aos assets. Para editar as fontes, use Lune 0.11.2 na raiz do projeto. A reconstrução das malhas é opcional e usa Python 3.14 com NumPy, Pillow e trimesh. Preserve o GLB comprado e os arquivos `Sucata*.b64`, `CranioRough.b64` e `CranioMetal.b64` extraídos do Studio.

```powershell
python Ferramentas/Metalurgia.py
lune run Ferramentas/Gerar --yard
./Ferramentas/Validar.ps1
```

A opção `--yard` reconstrói toda a pasta `Workspace.SteelWorld.Yard`. Salve antes qualquer edição manual feita nela. Para apenas conferir a sincronia com as fontes, use `lune run Ferramentas/Gerar --check`.

[Registro da versão anterior](Historico.md)
