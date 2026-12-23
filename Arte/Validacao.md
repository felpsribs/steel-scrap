# Steel Scrap • Validação da Liga de Aço

## Versão atual

A reorganização mantém os nove ícones feitos com as [capturas da oficina e do ringue](Referencia.png), os materiais e os efeitos da Liga de Aço. O arranjo usa as referências de áreas seguras e de navegação do UiLook do RoDesigner.

Uma cópia de teste executou no Roblox Studio com a câmera em 1452 × 772. O KitLint 0.1.137 do RoDesigner registrou 18 etapas e o cliente confirmou a restauração dos controles nativos. A rodada corresponde a uma versão intermediária. Em duas etapas, Melhorias e Coleção, o relatório registrou o HUD de volta na tela. Os resultados dessas etapas não validam essas abas. O roteiro de diagnóstico e o KitLint ficaram fora do arquivo principal.

O relatório apontou sobreposição entre ícones e legendas laterais e espaço insuficiente entre as abas do inventário. A versão final separa esses elementos. O relatório também marcou recortes e brilhos que ultrapassam a chapa, fundos metálicos atrás dos títulos e luzes dentro das prévias 3D. A revisão ajustou o espaço da retícula e retirou os pontos de luz da hierarquia das prévias. A inspeção visual final e a repetição do KitLint no desktop e no emulador móvel permanecem pendentes após a interrupção do controle do Studio.

A suíte Interface verifica a posição dos alvos, legendas, carga máxima, atalhos e controles de toque. Os testes de navegação em 677 × 280, 750 × 323, 1179 × 761 e 1452 × 714 usam áreas úteis simuladas. Conferem mudança de abas, guia de destino entre zonas, compra, progresso e entrada em um capítulo sem iniciar combate. A suíte Ranking verifica estatísticas com e sem partidas e o retorno ao placar.

Na versão atual, os testes com Lune usam instâncias locais e um relógio simulado. A suíte Metal percorre a loja, as abas do inventário, a fabricação, os painéis de robôs, missões e Mais, o seletor de duelos e o HUD. Ela verifica o movimento dos componentes, a mudança de câmera da peça, a saída antecipada, o retorno do foco e a desconexão do relógio depois do fechamento. As frequências abaixo são entradas da simulação. O desempenho de aparelhos físicos ainda precisa ser medido.

| Área de referência | Frequência simulada dos efeitos | Resultado local |
|---|---:|---|
| 800 × 360 | 30 Hz | Passou |
| 874 × 402 | 60 Hz | Passou |
| 1180 × 820 | 60 Hz | Passou |
| 1288 × 646 | 60 Hz | Passou |
| 1920 × 1080 | 144 Hz | Passou |

A suíte Interface também verifica a compra da próxima pá em sete tamanhos, a recusa de compras fora de ordem e a volta ao inventário. Os testes locais não medem a renderização das fontes pelo Roblox. Restam conferir no motor os recortes de tela, o contraste sobre o cenário em movimento, os glifos, a área de toque e o custo dos efeitos. O projeto mantém os salvamentos do Studio desativados e não inclui scripts de demonstração.

## Histórico da interface anterior

O KitLint do RoDesigner avaliou 11 telas em 5 áreas de visualização no Roblox Studio. Foram 55 verificações com **0 erros e 65 avisos**. A contagem inclui avisos repetidos entre telas e formatos.

| Perfil do simulador | Área da câmera em px | Erros | Avisos |
|---|---:|---:|---:|
| Computador, janela do editor | 1452 × 772 | 0 | 5 |
| Computador, Full HD | 1919 × 1079 | 0 | 6 |
| iPad de 10ª geração | 1179 × 819 | 0 | 15 |
| iPhone 17 Pro | 750 × 381 | 0 | 17 |
| Galaxy S22 Ultra | 677 × 338 | 0 | 22 |

As áreas são as medidas pelo cliente em paisagem. O roteiro percorreu HUD, configurações, inventário, montagem, fabricação, seleção de duelo, campanha, PvP, classificação, fila e combate. As cópias de teste usaram dados locais de materiais e uma luta simulada. O cliente registrou a restauração dos controles nativos depois do combate. O arquivo principal não contém esse roteiro.

### Avisos da interface anterior

| Regras | Decisão e impacto |
|---|---|
| PH-1, PH-7 | No Galaxy, preservar o tamanho dos alvos deixa o saldo e os comandos proporcionalmente maiores. A dica de coleta ocupa parte do centro até aparecer a ação de cavar. O direcional da luta também usa parte dessa área. |
| PH-12, PH-14 | No celular, os cinco golpes e ações ficam juntos à direita para deixar a mão esquerda livre para o direcional. Os três atalhos do HUD permanecem visíveis. |
| PH-13, TB-4, SPACING | Há margens menores que as sugeridas nos painéis compactos para acomodar textos, prévias e controles. |
| TB-1, TB-2, TB-5 | No iPad, o botão de saída e as ações ficam abaixo do tamanho recomendado para tablet. A margem superior do saldo é de 8 px. A composição preserva a visão do ringue e o espaço para movimentação. |
| MODAL_SCRIM, TAP_THROUGH | A oficina mantém a bancada iluminada para visualizar as cores. Arrastar sobre a ficha informativa também pode girar o robô. |
| BUTTON_LIKE_CARD, ROW_MISALIGNED | A amostra de pintura escura e alguns controles têm cores próximas às dos painéis. Contornos e a marca de seleção ajudam a distingui-los. Jogar é propositalmente mais alto que Carreira e PvP. |
| BACKDROP_INSET, OFFSCREEN | A estampa da fabricação termina na área segura, sobre um fundo que cobre a tela. Em Full HD a área de montagem excede a borda em 1 px, sem corte de controles. |

Nenhuma regra foi desativada. As marcas `KitRole` identificam painéis e ações de luta. Os avisos acima indicam pontos a conferir em aparelhos físicos, especialmente alcance do polegar e nomes compridos.

### Testes funcionais anteriores

As 17 suítes locais de `Ferramentas/Validar.ps1` passaram. O gerador também verificou os 39 scripts e o conteúdo da textura após serializar o lugar. Os testes locais não incluem publicação, compras reais nem uma partida entre servidores ao vivo.
