# Steel Scrap • Liga de Aço

Abra **Steel Scrap.rbxl** no Roblox Studio e inicie com **F5**. Esta revisão da Etapa 5 Polimento usa a oficina real e mantém o escopo anterior à etapa 6. O kit inicial mantém Gancho, Martelo, Impulso, Arranque, Mira, Couraça e Dínamo comuns, 45 CR e a pá original.

## Expansão do MVP

A branch `feat/expansao-mvp-demo` acrescenta níveis, bots, núcleos, cinco ligas, quatro regiões, evento, chefe e modo de demonstração. Consulte [Demonstracao.md](Demonstracao.md) para abrir o jogo, seguir o roteiro de apresentação e ver o que está pronto, provisório ou pendente.

## Robôs da oficina

[Rebite no Studio](Arte/Robos/Entrada.jpg) · [Coleção no Blender](Arte/Robos/Colecao.png) · [Modelos editáveis](Arte/Robos/Boxeadores.blend)

O chassi inicial é **Rebite**, com visor em grade, luvas de bronze e turbina nas costas. Em **Oficina → Montagem → Visuais → Chassi / Skin**, escolha **Ressaca**, **Ônix**, **Centurião**, **Shogun**, **Fornalha** ou **Bastião** e selecione **Aplicar**. As seis skins ficam disponíveis desde o início. A primeira amostra em **Cores** recupera a pintura de fábrica do modelo. O antigo Padrão continua disponível como **Clássico**. Veloz, Pesado e Titã mantêm os números salvos. A troca preserva os atributos e o equipamento do jogador.

Cada corpo usa 15 malhas rígidas de Blender ligadas aos motores de combate. A broca, a marreta e o pistão substituem a luva do lado equipado. O cliente monta as carenagens em sequência, compartilha cópias da mesma pintura e mantém a versão simplificada se faltar memória ou acesso a EditableMesh. As prévias de peças isoladas na Fabricação continuam mostrando o encaixe original.

A modelagem seguiu as orientações de escala e pivôs do guia de malhas do RoDesigner. Para reproduzir os arquivos de arte, execute `blender -b --factory-startup -P Ferramentas/Boxeadores.py` na raiz. O comando sobrescreve a cena Blender, a prévia e os pacotes de malhas. Para incorporar os pacotes ao jogo, execute `lune run Ferramentas/Gerar`. A suíte `Robos` valida as faces, cores, articulações, índices salvos e atributos dos lutadores.

## Ferro Velho • Doca 09

Em **F5 → Jogar**, o Quebra-Mar aparece apoiado no antebraço sobre a mesa de desmonte. Passe pela direita para alcançar a oficina de luzes ciano. Os lacres amarelos identificam as pilhas que aceitam escavação. O servidor continua validando distância, reserva, capacidade e entrega da coleta.

[Comparar com o conceito](Arte/FerroVelho/Revisao/Comparacao.html) · [Modelos, materiais e testes no Studio](Arte/FerroVelho/README.md)

O editor exibe uma prévia parcial. Na partida, o cliente monta as malhas e os materiais incorporados ao place. Veja as condições de carregamento e as limitações de publicação na documentação do pátio.

## Arte da interface

A interface combina aço grafite, rebites, sinalização âmbar e iluminação ciano. A abertura em etapas e a revelação de itens usam como referência a demonstração Aurora do [RoDesigner](https://rodesigner.com/). As chapas e partículas vêm do tema Works e dos atlas de efeitos do UiLook. Bangers identifica a marca, Oswald destaca as ações principais e Montserrat e Builder Sans organizam títulos e valores.

`Widgets.luau` monta os componentes. `Metal.luau` anima as garras, a abertura das chapas, a solda, as retículas e o trajeto das coletas. Um relógio local atende as camadas visuais enquanto há efeitos ativos. Em **Configurações → Animações da HUD**, desative esses efeitos sem mudar o tempo dos golpes nem da escavação.

`Entrega.luau` compara perfis sucessivos do servidor. Quando uma fabricação libera uma peça, a câmera da vitrine gira em torno do modelo do próprio jogo. As qualidades épica e lendária ganham uma segunda descarga de luz. Toque na tela para abreviar a revelação.

| Arquivo | Uso | ID de imagem opcional em Config |
|---|---|---|
| [Arena.png](Arte/Arena.png) | 18 ícones originais, 6 × 3 | `C.ArenaAtlas` |
| [Forja.png](Arte/Forja.png) | 9 ícones novos do RoDesigner, 3 × 3, a partir da [oficina e do ringue](Arte/Referencia.png) | `C.ForjaAtlas` |
| [Casco.png](Arte/Casco.png) | Chapa chanfrada do botão, dividida em nove fatias | `C.Casco` |

O gerador incorpora as três versões `.b64` ao arquivo do jogo e verifica os blocos após a serialização. Quando o ID é zero, o cliente tenta criar uma `EditableImage` compartilhada por textura. Se o dispositivo ou a experiência não permitir, os ícones disponíveis do UiLook e um acabamento alternativo assumem a exibição. Para usar os PNGs por ID, mantenha as dimensões originais e atualize os campos correspondentes de `src/ReplicatedStorage/Steel/Config.luau`. O campo `C.Atlas` continua reservado ao formato legado 4 × 4.

## Do menu à oficina

A tela de entrada mostra seu robô na plataforma da oficina do mapa. Use **Jogar** ou Enter para entrar no Ferro Velho. Em **Configurações**, ajuste os sons do menu e a movimentação da câmera. No controle, navegue com o direcional, confirme com A e volte com B. As preferências valem para o menu atual. O HUD e os comandos de movimento voltam ao entrar. O menu não se repete após a morte nem na transferência ou no retorno de um duelo.

A adaptação do **UIverse Main Menu** mantém os painéis, os sons de interação e as animações de escala e câmera do preset. O módulo Hangar posiciona a câmera na própria oficina do mapa. Ele oculta os personagens somente para quem está usando o menu ou a Montagem. Ao sair, a visibilidade volta ao estado anterior e PlayerCamera devolve a câmera ao controlador do Roblox em modo Custom, com o Humanoid do personagem atual como alvo. A Montagem gira o robô sobre o berço da oficina, mantendo as máquinas fixas.

## HUD

O saldo de CR e a sucata ficam juntos na parte superior. A barra segmentada indica quanto da capacidade da pá está ocupado. Toque no saldo para abrir o Inventário.

- **Robôs** mostra o robô atual em 3D. Alterne entre Resumo, Equipamento e Melhorias. Selecione **Localizar montagem** ou **Localizar fabricação** para destacar o portal da oficina e a bancada. A distância aparece sob o saldo. Feche a indicação pelo × ou abra a bancada de destino.
- **Inventário** agrupa Materiais, Peças e Coleção. Consulte a qualidade de cada peça e veja quais modelos de braços e pernas já foram fabricados para cada lado. A troca de equipamento acontece na Montagem.
- **Loja** abre a vitrine de pás diretamente. Também há um atalho dentro do Inventário.
- **Missões** reúne os desafios da campanha, as primeiras vitórias e os prêmios por vitória. O servidor concede os bônus automaticamente. **Ver desafio** abre o capítulo correspondente.
- **Ranking** alterna entre as ligas do servidor e suas estatísticas de campanha e PvP. Use R ou o direcional para cima para abrir o placar. A engrenagem no canto inferior direito abre os ajustes da sessão.
- **JOGAR** fica no centro da borda inferior. Escolha Campanha ou PvP. A busca por adversário só começa depois da confirmação de entrada na fila.

No celular em paisagem, **Robôs** e **Itens** dividem a primeira linha à esquerda, com a Loja logo abaixo. **Missões** e **Mais** ocupam a lateral direita. Em **Mais**, escolha Ranking ou Ajustes. Os atalhos ficam fora da área do analógico e consideram a posição do pulo. Em janelas estreitas o jogo usa a mesma composição compacta.

No **Inventário** (B ou direcional para baixo), a mesma faixa da Fabricação mostra chapas, engrenagens, cobalto, ítrio, cristais e créditos. A capacidade aparece junto à lista de materiais. Cada botão de venda exibe o valor da pilha inteira. Abaixo da pá, veja a próxima melhoria e seu preço. Em telas pequenas, role o conteúdo para acessar todas as opções.

Em **Inventário → Loja**, selecione uma das cinco pás para comparar capacidade, voltas, arco de acerto e chances por material. Só a melhoria imediatamente seguinte está à venda. A compra continua em CR e depende da validação do servidor. **Voltar** recupera a aba e a posição anterior do Inventário.

No **Ferro Velho**, aproxime-se de um monte livre. Use **E** no teclado, **X** no controle ou toque no aviso **Cavar** sobre a sucata. O servidor confere a distância e reserva o monte durante a escavação. A interação volta quando o monte fica disponível.

O Inventário traz o título e o botão **Sair** no próprio painel, acima dos materiais. Na Montagem e na Fabricação, **Sair** continua na barra superior da tela.

## Duas estações

1. Caminhe até o pórtico **Oficina** no Ferro Velho e interaja com ele. Na oficina, aproxime-se do console de Montagem ou da impressora de Fabricação. A interação aparece junto à bancada. Para voltar, use o portal **Ferro Velho**. Na **Montagem**, arraste o robô para girar, use a roda do mouse ou os botões de zoom e teste o giro automático, com uma volta a cada 30 segundos. O nome do robô aparece acima do piloto e o título da estação fica centralizado na faixa superior. A aba **Cores** reúne pintura, adesivo e número. **Braços** dá acesso aos sete encaixes e aos itens disponíveis para cada lado. **Visuais** reúne nome, chassi e pose.
2. Use **Restaurar** para desfazer a prévia e voltar à câmera inicial. **Aplicar alterações** grava o conjunto equipado. **Sair** descarta alterações pendentes. A confirmação do nome é independente dessas ações.
3. Feche a Montagem, caminhe até a impressora e abra **Fabricação**. Cada cartão mostra a peça isolada. Toque na imagem para ampliá-la e comparar seu saldo com o custo. Selecione **Catálogo** para voltar. O botão **Fabricar** confirma o gasto e coloca a peça no inventário daquele lado.
4. Para o primeiro projeto, junte 8 chapas, 2 engrenagens e 70 CR para uma perna Leve. Para obter créditos, venda sucata excedente ou vença na campanha. Use **Ver qualidades** para melhorar um encaixe ou acessar a Refinaria. A qualidade continua disponível ao trocar o modelo.
5. Saia da Fabricação e volte a pé ao console de Montagem. Na aba **Braços**, selecione a perna correspondente, marque o modelo Leve e aplique. Confira a velocidade e a defesa. Para usar o mesmo modelo nos dois lados, fabrique um por lado.
6. Abra **JOGAR** com o botão central, a tecla 3 ou Y no controle. Em **Campanha**, escolha Caldeira e clique em **Lutar**. Para enfrentar outra pessoa, selecione **PvP** e confirme em **Entrar na fila**.

### Combate

Na entrada, a câmera acompanha cada robô até a pose e abre o plano para mostrar os dois cantos. A luz azul ou vermelha acompanha o robô pelo box. Os refletores da apresentação se apagam antes da contagem. Com a opção de movimento reduzido do Roblox, a câmera evita o giro de apresentação, os cortes da suprema e o tremor de impacto.

O cliente combina a posição dos pés, do tronco e das luvas ao interromper um movimento. O servidor continua definindo o instante de contato. A ficha de entrada usa os tempos do guia Motion do RoDesigner, com 250 ms para entrar e 180 ms para sair.

A câmera acompanha o adversário por cima do ombro direito. Use W e S para controlar a distância e A e D para circular. Quando seu robô cair, aperte **Espaço** repetidamente, pressione **A** no controle ou toque no painel **Levantar**. Você tem 10 segundos para encher a barra. O painel mostra o tempo restante e a segunda queda exige mais esforço. Segurar o botão conta uma vez. O adversário e os espectadores veem a contagem de 1 a 10, interrompida assim que o robô começa a levantar. Se o tempo acabar ou se você cair pela terceira vez, a luta termina por nocaute.

Quem se levanta recupera toda a vida. O adversário mantém a vida restante. Ambos conservam a carga da suprema. Aos 210 segundos de combate ativo, o desempate considera quedas e depois a porcentagem de vida.

| Ação | PC | Controle |
|---|---|---|
| Jab com mãos alternadas | Clique esquerdo, segure para encadear | LT |
| Cruzado forte | Clique direito | RT |
| Guarda | Segure F | LB |
| Esquiva | Espaço com direção ou sem direção para recuar | A |
| Suprema com carga cheia | Q | Y |
| Emotes | X abre e fecha a roda. Clique ou use 1 a 4 | ↑ abre, direcional escolhe, A confirma, B fecha |
| Habilidades de cada braço | Segure 1 ou 2 por 0,45 s | Segure X ou RB |

**Sair** fica abaixo do placar. A roda de emotes inclui Guarda de aço, Punho ao alto, Sobrecarga e Pode vir. Toque no centro da roda para fechar. Enquanto ela estiver aberta, os atalhos de golpe ficam suspensos.

Durante a recuperação, a barra azul mostra o progresso e a faixa de tempo encurta. O núcleo volta a acender à medida que o robô se apoia nas manoplas. Os sons ficam mais agudos conforme a barra enche. Nos últimos três segundos, o painel avisa que o tempo está acabando.

No celular, toque em **Leve** ou **Forte** para socar. Segure para carregar a habilidade do braço correspondente. Toque no círculo com a carga completa para usar a suprema. O primeiro soco precisa acertar sem bloqueio para iniciar a sequência. O preenchimento branco do escudo diminui com cada golpe bloqueado. Solte a guarda para recuperar resistência. Você pode esquivar segurando a guarda. Ataque durante a preparação de um golpe ou após uma esquiva perfeita para contra-atacar. A parte branca da barra de vida pode se recuperar após uma pausa. Um golpe forte anula essa recuperação.

### Arena

Use **Jogar → Assistir** para acompanhar uma luta do mesmo servidor. O jogo dá preferência ao PvP e, entre partidas do mesmo tipo, à mais antiga. Sair como espectador não afeta o placar. Cada jogador vê na primeira fila até oito avatares de amigos, ou quatro em dispositivos com toque. Os lugares continuam com personagens clássicos quando a lista ou os avatares estão indisponíveis.

A largura do ringue entre lados paralelos é de 33,6 studs. A escala do estádio, a área de combate e os tempos de recuperação ficam em `Config.Ring` e `Config.Combat`. Para reconstruir o estádio depois de editar a geometria, use `lune run Ferramentas/Gerar --arena`. Esse modo substitui o conteúdo da pasta Arena e atualiza a câmera do editor. O comando normal mantém as edições do mapa.

### Cenário da oficina

O mapa (`src/ServerScriptService/Oficina.luau`) guarda colisão, telas, luzes e uma versão simples de cada volume. No cliente, `Equipamentos.client.luau` troca esses volumes pelos 24 modelos e anima braços, anel, auxiliar, bancada e fabricação. Se um modelo não carregar, o volume simples continua no lugar.

Os 24 modelos já estão publicados no Roblox. Depois de clonar ou atualizar o repositório, basta abrir `Steel Scrap.rbxl` no Studio com internet: ninguém precisa reenviar nada. Os IDs dos assets, das malhas e das texturas, o dono e a experiência privada ficam em um só lugar, `src/ReplicatedStorage/Steel/OficinaAssets.luau`. O `Gerar` monta `ReplicatedStorage.OficinaModelos` a partir dessa lista.

A experiência privada precisa de duas opções em **Experience Settings → Security**: **Allow Mesh / Image APIs**, usada pelos robôs, pelo Ferro Velho e pelos ícones (sem ela aparecem as versões simples), e **Enable Studio Access to API Services**, para testar o salvamento no Studio. O arquivo local não depende da primeira.

Para trocar um modelo, publique o novo GLB na conta dona, atualize os IDs e o `sha256` no registro e rode `Gerar`. O teste `Ferramentas/Oficina` acusa um GLB alterado que ainda não foi publicado.

O Roblox limita a memória de malhas criadas no cliente, usada pelo Ferro Velho e pelos robôs. Os modelos publicados não entram nessa conta. As peças em exposição usam a carenagem de um robô (cerca de 7 MB) e são descartadas quando o jogador sai da oficina.

Após mudar `Oficina.luau`, regenere com `Gerar --oficina`. No celular, as luzes caem de 26 para 15 no mapa, sem sombra dinâmica. Para simular, ative o atributo `ModoLeve` em `SteelWorld.Shop` antes do F5.

### Controles da oficina

No controle, LB e RB giram o robô, LT e RT ajustam o zoom na Montagem. Use A para selecionar e B para sair. No teclado, X fecha a estação. No celular em paisagem, arraste o robô e deslize a lista da lateral para ver as opções abaixo.

## Estoque na Fabricação

A barra superior mostra a quantidade de cada material e os créditos. Os mesmos ícones aparecem nas receitas. A chapa oxidada é uma placa alaranjada com rebites, a engrenagem é verde, a liga de cobalto aparece como lingotes azuis, a fibra de ítrio como uma bobina violeta e o cristal solar como uma gema dourada. A moeda redonda representa créditos.

O primeiro número indica o que você tem, o segundo indica o custo. Em vermelho, 1 / 2 significa que falta uma unidade. Em verde, 1 / 1 já é suficiente. Abra a imagem de uma peça para ver os nomes e os valores da receita. Os projetos de qualidade e a Refinaria aceitam sucata misturada. Quando há sucata suficiente, a ficha mostra quanto será usado de cada material, começando pelos mais baratos.

## Nome do robô

Em **Visuais**, selecione **Escolher nome grátis**, digite de 2 a 20 caracteres e confirme. O número é independente. A primeira escolha aprovada é gratuita. Se o filtro recusar o nome ou o serviço estiver indisponível, a escolha ou o crédito permanece. O servidor verifica o texto pelo TextService para exibição pública e o filtra novamente na entrada. Até a verificação, usa o nome predefinido.

As outras trocas usam um crédito por nome aprovado. O ID do Developer Product não foi fornecido. Por isso, **C.RenameProduct = 0** em **ReplicatedStorage → Steel → Config** mantém novas compras desativadas. Para habilitá-las em uma experiência publicada, cadastre o produto de uma troca de nome nessa experiência, configure o preço no Creator Dashboard e substitua o zero pelo ID numérico do produto. O passe da pá é separado. O botão de compra exige perfil com persistência ativa.

O servidor usa ProcessReceipt e registra o identificador da compra junto com o crédito antes de confirmar o recebimento. Ao integrar outros produtos, mantenha um único ProcessReceipt e encaminhe cada ID para o tratamento correspondente. Os campos opcionais savedName, renames e receipts preservam a versão 1. O cliente recebe o nome público aprovado, a indicação de primeira escolha e o saldo de trocas.

## Receitas de modelo por lado

Custos e atributos são provisórios. O dano abaixo é bruto com equipamento comum. A velocidade do robô afeta o intervalo real. As três colunas de material representam Chapa oxidada, Engrenagem e Liga de cobalto.

| Modelo | CR | Chapa | Engrenagem | Cobalto | Atributos de referência |
|---|---:|---:|---:|---:|---|
| Marreta | 150 | 14 | 4 | 2 | 7 ou 18 de dano, 7,5 studs, 9 ou 19 EN |
| Broca | 110 | 10 | 4 | 1 | 6 ou 15 de dano, 6,9 studs, 8 ou 18 EN |
| Punho de pistão | 80 | 9 | 3 | 0 | 6 ou 14 de dano, 7 studs, 8 ou 18 EN |
| Leve | 70 | 8 | 2 | 0 | −2 pontos percentuais de defesa e +2 de velocidade |
| Industrial | 100 | 10 | 4 | 0 | +2 pontos percentuais de defesa e +1 de velocidade |
| Blindada | 150 | 14 | 4 | 2 | +6 pontos percentuais de defesa e −1 de velocidade |

- **Impacto sísmico** custa 36 EN e causa 34 de dano bruto. Um acerto direto empurra o alvo até 3,6 studs, respeitando os limites do ringue.
- **Perfuração** custa 30 EN. São quatro impactos de 6, com 55% de penetração de defesa. A guarda deixa passar 20% do dano.
- **Sobrecarga** custa 31 EN. São três socos de 7. Sair do alcance ou esquivar durante a sequência pode evitar os impactos seguintes.

Projetos de qualidade gastam primeiro a sucata de menor valor. A Refinaria calcula as probabilidades somente entre as qualidades ainda não obtidas, respeita o piso do material e recusa o pedido se nada novo puder sair. O servidor verifica bancada, distância, inventário, custo e lado antes do débito.

## Compatibilidade e dados

Os campos opcionais models e forged registram a seleção e as peças fabricadas por encaixe. A versão do perfil continua em 1. Sem esses campos, o jogo conserva o conjunto original, os níveis existentes, créditos, materiais, progresso da campanha e classificação. Uma seleção inválida volta ao modelo de fábrica. A classificação PvP considera também os novos modelos. O peso provisório é de meio nível por membro modificado antes da média dos sete encaixes.

No Studio, o salvamento continua desligado por padrão. Use uma experiência de teste isolada para verificar persistência. Evite alternar servidores com versões antigas e novas ao publicar. Um servidor antigo não preserva campos que ainda não conhece.

## Validação

Consulte Resultados.txt para a execução local das 22 suítes com Lune 0.11.2. Elas incluem o fluxo de dois jogadores simulados, 64 combinações de montagem e chassi, oito poses, 100 lutas da campanha e 288 duelos simulados. As verificações cobrem os 19 conjuntos isolados, as duas interfaces, o zoom, a validação da montagem completa e os nomes. Os testes usam simulações de filtro, controle e recibos. A expulsão de SameID é esperada no teste de perfil aberto em duplicidade.

A suíte Duelo cobre o enquadramento dos dois jogadores, a câmera sob o telão e os cortes da suprema em três proporções de tela. A suíte Armas testa guarda, esquiva, contra-ataque, recuperação entre quedas e suprema. Cada confronto entre pares de braços tem 48 partidas com três estratégias e lados alternados. Os resultados em Resultados.txt servem de referência para ajustar o equilíbrio em partidas reais.

A estimativa de créditos por minuto supõe vendas integrais e seis segundos entre atividades. Essas condições favorecem o combate. As receitas exigem sucata comum e engrenagens do Ferro Velho, que as vitórias não fornecem. Os prêmios existentes foram mantidos.

A suíte Enquadramento verifica 30 vistas da oficina em seis resoluções, incluindo a visibilidade de cinco pontos do robô e a restauração da câmera. A suíte Interface simula a entrada, a navegação por controle, o bloqueio do HUD, o enquadramento em cinco telas, o renascimento e os seis saldos e as ações do Inventário. A suíte Testar verifica as interações próximas e distantes, os antigos pedidos de teleporte e a entrada de jogadores em trânsito. O gerador confere os dois pórticos e os scripts incorporados ao arquivo.

A suíte Metal exercita o relógio de efeitos, a entrega de peças e o foco depois de fechar a vitrine. Veja a [cobertura de testes da interface](Arte/Validacao.md) para distinguir a simulação local das verificações no Studio.

### Roteiro de validação no Studio

- Teste a câmera depois de jogar, atravessar cada portal, sair da Montagem, concluir um duelo e renascer. Caminhe em mais de uma direção e gire a visão. Durante a exploração, o alvo de Workspace.CurrentCamera deve ser o Humanoid do personagem atual. A Montagem e a luta usam Scriptable somente durante a cena.

- Use F5 e aguarde o robô. Confira o logotipo, a câmera, as faíscas, os sons do preset e o contraste no celular em paisagem. Teste teclado, toque e controle. Tente andar ou abrir o Inventário antes de jogar. Teste os dois ajustes, entre e reinicie o personagem. O menu deve ficar fechado.
- Atravesse os dois portais e confira as placas, o alcance da interação e as colisões. As teclas 1, 2 e 4 e o direcional lateral não devem transportar o jogador. A partida PvP mantém sua transferência de servidor.
- Aproxime-se de uma pilha livre. Confira a indicação de E junto à sucata, a interação por toque ou controle e o desaparecimento do aviso durante a coleta. Teste a entrada de um segundo jogador no mesmo monte.
- Confira os dois saldos, a barra de carga, o botão JOGAR e a entrada dos dois modos. No celular, confira o espaço dos controles nativos, o menu Mais e a volta ao HUD. Alterne as abas, acompanhe um destino até a oficina e feche o guia. Verifique a leitura das cinco pilhas no Inventário, o saldo após venda, a barra de capacidade e o preço da próxima pá. Teste o fim da rolagem. Meça o desempenho no celular durante a entrada e o giro do robô.

- Verifique a chegada sem abertura automática. Abra cada painel sozinho e confira a cobertura da tela até a borda superior. Teste o acesso aos botões do Roblox, amplie uma peça e confira o nome do robô acima do piloto. Confirme que a Montagem sempre mostra o robô completo e que a impressora mostra a peça escolhida.
- Em experiência de teste com persistência ativa, confira a primeira escolha do nome, a reentrada, a recusa do filtro e a concessão de um único crédito por recibo. Não houve compra real nem acesso ao serviço de filtragem ao vivo na validação local.
- Confirme o kit inicial e as duas bancadas. Tente fabricar sem saldo, depois com saldo, repita o pedido e confira se o segundo não debita. Teste equipar no lado errado.
- Combine Marreta e Broca, troque uma por Pistão e reveze os lados. Observe o encaixe das peças no giro, na entrada, na guarda e no nocaute.
- Em Servidor e clientes, abra dois clientes, entre na fila nos dois e teste golpes, esquivas e abandono com atraso de rede. No Studio o pareamento é local.
- Em uma cópia publicada, confira a reentrada depois de salvar e a transferência PvP. Confira o painel em celular físico e controle. Esses testes manuais não foram realizados nesta etapa.

## Manutenção

A fonte editável fica em src. Os parâmetros estão em src/ReplicatedStorage/Steel/Config.luau. Para sincronizar o jogo e validar os scripts, execute os comandos abaixo na raiz do projeto.

```powershell
lune run Ferramentas/Gerar
./Ferramentas/Validar.ps1
```

O gerador usa o place incluído como base para preservar o cenário. A opção `--check` confere o conteúdo sem escrever. Para reconstruir a geometria após alterar `Yard.luau`, use `lune run Ferramentas/Gerar --yard`. Essa opção substitui toda a pasta `Workspace.SteelWorld.Yard`, inclusive alterações manuais, e restaura a luz e a câmera da prévia. O fluxo .github/workflows/validar.yml repete a validação no GitHub Actions. A execução local está em Resultados.txt.

## Opções para decisão futura

As propostas abaixo estão fora do catálogo ativo. As estimativas de produção usam CR e sucata total.

| Encaixe | Projeto | Vantagem | Desvantagem | Custo estimado |
|---|---|---|---|---|
| Cabeça | Sentinela | +15% de eficiência da guarda | −5% de velocidade | 120 CR e 14 sucatas |
| Cabeça | Predador | +10% de dano | −10% de resistência | 160 CR e 18 sucatas |
| Cabeça | Radar | Alerta antecipado de especial | +10% no gasto de energia | 180 CR e 20 sucatas |
| Núcleo | Reator | +30 de energia máxima | −10% de regeneração | 150 CR e 16 sucatas |
| Núcleo | Turbo | +25% de regeneração | −15 de energia máxima | 200 CR e 20 sucatas |
| Núcleo | Instável | +30% no dano especial | +15 EN no especial | 250 CR e 24 sucatas |
| Peitoral | Fortaleza | +45 de vida | −15% de velocidade | 180 CR e 20 sucatas |
| Peitoral | Carbono | +12% de velocidade | −20 de vida | 160 CR e 18 sucatas |
| Peitoral | Absorvedor | −20% de dano recebido na guarda | +25% de gasto na guarda | 220 CR e 22 sucatas |

Lança-chamas, arpão, mangual e serra ficam para depois da validação do primeiro trio.
