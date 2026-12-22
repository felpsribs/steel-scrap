# Steel Scrap • Etapa 5 | HUD, progressão e duelos

Abra **Steel Scrap.rbxl** no Roblox Studio e inicie com **F5**. Esta revisão da Etapa 5 Polimento usa a oficina real e mantém o escopo anterior à etapa 6. O kit inicial mantém Gancho, Martelo, Impulso, Arranque, Mira, Couraça e Dínamo comuns, 45 CR e a pá original.

## Do menu à oficina

A tela de entrada mostra seu robô na plataforma da oficina do mapa. Use **Jogar** ou Enter para entrar no Ferro Velho. Em **Configurações**, ajuste os sons do menu e a movimentação da câmera. No controle, navegue com o direcional, confirme com A e volte com B. As preferências valem para o menu atual. O HUD e os comandos de movimento voltam ao entrar. O menu não se repete após a morte nem na transferência ou no retorno de um duelo.

A adaptação do **UIverse Main Menu** mantém os painéis, os sons de interação e as animações de escala e câmera do preset. O módulo Hangar posiciona a câmera na própria oficina do mapa. Ele oculta os personagens somente para quem está usando o menu ou a Montagem. Ao sair, a visibilidade volta ao estado anterior e PlayerCamera devolve a câmera ao controlador do Roblox em modo Custom, com o Humanoid do personagem atual como alvo. A Montagem gira o robô sobre o berço da oficina, mantendo as máquinas fixas.

## HUD

- No canto superior direito, a primeira linha mostra a sucata e a barra de capacidade. A segunda mostra os créditos em CR. O bloco usa o espaço ao lado da barra do Roblox, respeitando os recortes do celular. Os dois ícones vêm de Resources, o mesmo módulo usado pelo Inventário.
- Logo abaixo do saldo, selecione **Mochila** para abrir o Inventário ou a engrenagem para configurar as animações da HUD e o giro automático. Os ajustes duram até o fim da sessão. A classificação está em **Configurações → Ver classificação**, em R ou no direcional para cima.
- Na parte inferior, **Carreira** abre os capítulos e **PvP** abre o competitivo. Quando há espaço, os botões mostram o próximo capítulo e a pontuação. A busca só começa ao confirmar **Entrar na fila**.
- Com a mochila cheia, a barra muda de cor e aparece **Vender**. O botão abre o Inventário para você escolher o material. Nenhuma venda é automática. Também é possível tocar nos saldos para abrir o Inventário.

No **Inventário** (B ou direcional para baixo), a mesma faixa da Fabricação mostra chapas, engrenagens, cobalto, ítrio, cristais e créditos. A capacidade aparece junto à lista de materiais. Cada botão de venda exibe o valor da pilha inteira. Abaixo da pá, veja a próxima melhoria e seu preço. Em telas pequenas, role o conteúdo para acessar todas as opções.

No **Ferro Velho**, aproxime-se de um monte livre. Use **E** no teclado, **X** no controle ou toque no aviso **Cavar** sobre a sucata. No relógio, acerte o arco com Espaço, clique, toque ou A no controle. A legenda acompanha o dispositivo em uso. O servidor confere a distância e reserva o monte durante a escavação. A interação volta quando o monte fica disponível.

O Inventário traz o título e o botão **Sair** no próprio painel, acima dos materiais. Na Montagem e na Fabricação, **Sair** continua na barra superior da tela.

## Duas estações

1. Caminhe até o pórtico **Oficina** no Ferro Velho e interaja com ele. Na oficina, aproxime-se do console de Montagem ou da impressora de Fabricação. A interação aparece junto à bancada. Para voltar, use o portal **Ferro Velho**. Na **Montagem**, arraste o robô para girar, use a roda do mouse ou os botões de zoom e teste o giro automático, com uma volta a cada 30 segundos. O nome do robô aparece acima do piloto e o título da estação fica centralizado na faixa superior. A aba **Cores** reúne pintura, adesivo e número. **Braços** dá acesso aos sete encaixes e aos itens disponíveis para cada lado. **Visuais** reúne nome, chassi e pose.
2. Use **Restaurar** para desfazer a prévia e voltar à câmera inicial. **Aplicar alterações** grava o conjunto equipado. **Sair** descarta alterações pendentes. A confirmação do nome é independente dessas ações.
3. Feche a Montagem, caminhe até a impressora e abra **Fabricação**. Cada cartão mostra a peça isolada. Toque na imagem para ampliá-la e comparar seu saldo com o custo. Selecione **Catálogo** para voltar. O botão **Fabricar** confirma o gasto e coloca a peça no inventário daquele lado.
4. Para o primeiro projeto, junte 8 chapas, 2 engrenagens e 70 CR para uma perna Leve. Para obter créditos, venda sucata excedente ou vença na campanha. Use **Ver qualidades** para melhorar um encaixe ou acessar a Refinaria. A qualidade continua disponível ao trocar o modelo.
5. Saia da Fabricação e volte a pé ao console de Montagem. Na aba **Braços**, selecione a perna correspondente, marque o modelo Leve e aplique. Confira a velocidade e a defesa. Para usar o mesmo modelo nos dois lados, fabrique um por lado.
6. Com os painéis fechados, selecione **Carreira** ou **PvP**. A tecla 3 e o botão Y abrem a escolha de modo. Clique com o botão esquerdo ou direito para o golpe do respectivo braço. Segure por 0,45 s para disparar a habilidade. No controle, use LT ou RT. No celular, segure o botão do braço. Guarda em F, esquiva em Espaço e especial em X.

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
| Marreta | 150 | 14 | 4 | 2 | 24 de dano, 7,5 studs, 1,21 s, 26 EN |
| Broca | 110 | 10 | 4 | 1 | 16 de dano, 6,9 studs, 0,65 s, 14 EN |
| Punho de pistão | 80 | 9 | 3 | 0 | 13 de dano, 7 studs, 0,55 s, 13 EN |
| Leve | 70 | 8 | 2 | 0 | −2 pontos percentuais de defesa e +2 de velocidade |
| Industrial | 100 | 10 | 4 | 0 | +2 pontos percentuais de defesa e +1 de velocidade |
| Blindada | 150 | 14 | 4 | 2 | +6 pontos percentuais de defesa e −1 de velocidade |

- **Impacto sísmico** custa 36 EN e causa 34 de dano bruto. Um acerto direto empurra o alvo até 3,6 studs, respeitando os limites do ringue.
- **Perfuração** custa 30 EN. São quatro impactos de 6, com 55% de penetração de defesa. A guarda deixa passar 72% do dano.
- **Sobrecarga** custa 31 EN. São três socos de 9. Sair do alcance ou esquivar durante a sequência pode evitar os impactos seguintes.

Projetos de qualidade gastam primeiro a sucata de menor valor. A Refinaria calcula as probabilidades somente entre as qualidades ainda não obtidas, respeita o piso do material e recusa o pedido se nada novo puder sair. O servidor verifica bancada, distância, inventário, custo e lado antes do débito.

O preço da Refinaria depende das qualidades que ainda faltam naquele encaixe. Cada sorteio usa o saldo atual e exige o preço mostrado na tela. Se outro pedido mudar o preço, a bancada atualiza os dados sem cobrar o valor novo.

| Qualidades restantes | Sucata | CR |
|---|---:|---:|
| 4 | 5 | 12 |
| 3 | 9 | 36 |
| 2 | 16 | 90 |
| 1 | Custo do projeto restante | Preço do projeto restante |

Partindo do conjunto comum, se a lendária sair por último, os quatro sorteios custam 62 sucatas e 378 CR no total. O projeto direto da lendária continua custando 32 sucatas e 240 CR. O uso de material nobre pode antecipar o resultado.

## Pareamento e salvamento

A fila usa a média das peças e o Elo, com limites adicionais para o ataque ajustado pela velocidade e pelo modelo dos braços, a resistência efetiva e a velocidade. A diferença relativa ao robô mais fraco em cada atributo pode chegar a 20%, 22% e 30%, respectivamente. São limites de teste. A espera amplia apenas a tolerância de Elo. Os atributos de combate do robô continuam iguais.

Os pedidos da versão nova usam a fila temporária `Steel_Duelos_2`. Uma página é compartilhada por servidor a cada cinco segundos, com até cinco itens por participante disponível e teto de cem itens. As páginas avançam pelo horário e pela chave. O servidor de destino confere a compatibilidade de novo. A partir desta mudança, servidores de versões diferentes buscam em filas separadas.

Um encerramento coletivo preserva lutas já decididas e anula as indefinidas. A saída voluntária continua valendo abandono. Se o personagem morrer à espera do adversário na sala reservada, o servidor tenta voltar ao pátio. Caso o transporte falhe, o jogador pode continuar jogando. Ao receber outro pedido de salvamento durante uma gravação, o servidor reúne as novas alterações para atualizar o perfil logo em seguida.

## Compatibilidade e dados

Os campos opcionais models e forged registram a seleção e as peças fabricadas por encaixe. A versão do perfil continua em 1. Sem esses campos, o jogo conserva o conjunto original, os níveis existentes, créditos, materiais, progresso da campanha e classificação. Uma seleção inválida volta ao modelo de fábrica. A classificação PvP considera também os novos modelos. O peso provisório é de meio nível por membro modificado antes da média dos sete encaixes.

No Studio, o salvamento continua desligado por padrão. Use uma experiência de teste isolada para verificar persistência. Evite alternar servidores com versões antigas e novas ao publicar. Um servidor antigo não preserva campos que ainda não conhece.

## Validação

Consulte Resultados.txt para a execução local das 17 suítes com Lune 0.11.2. Elas incluem o fluxo de dois jogadores simulados, 64 combinações de montagem e chassi, oito poses, 100 lutas da campanha e 288 duelos simulados. As verificações cobrem os 19 conjuntos isolados, as duas interfaces, o zoom, a validação da montagem completa e os nomes. Os testes usam simulações de filtro, controle e recibos. A expulsão de SameID é esperada no teste de perfil aberto em duplicidade.

No teste de armas, cada confronto teve 48 partidas distribuídas entre três estratégias e lados alternados. A Marreta venceu a Broca em 27, o Pistão venceu a Marreta em 26 e o Pistão venceu a Broca em 28. Contra o kit de fábrica, as armas novas venceram 32, 41 e 43 vezes, respectivamente para Marreta, Broca e Pistão. A diferença de força merece acompanhamento em PvP real. O teste mede pares iguais de cada arma, sem representar todas as combinações mistas ou jogadores humanos.

A estimativa de créditos por minuto supõe vendas integrais e seis segundos entre atividades. O piloto simulado venceu todas as lutas de campanha. Essas condições favorecem o combate. As receitas exigem sucata comum e engrenagens do Ferro Velho, que as vitórias não fornecem. Os prêmios existentes foram mantidos.

A suíte Competitivo testa filas de 30 e 60 participantes num servidor e distribuídas em servidores diferentes. A suíte Testar roda também com `--sala` para simular a chegada ao PvP. A suíte Progresso cobre as 24 ordens de refinamento com chapas comuns. A suíte Perfis simula duas vitórias durante uma gravação lenta.

A suíte Enquadramento verifica 30 vistas da oficina em seis resoluções, incluindo a visibilidade de cinco pontos do robô e a restauração da câmera. A suíte Interface simula a entrada, a navegação por controle, o bloqueio do HUD, o enquadramento em cinco telas, o renascimento e os seis saldos e as ações do Inventário. A suíte Testar verifica as interações próximas e distantes, os antigos pedidos de teleporte e a entrada de jogadores em trânsito. O gerador confere os dois pórticos e os scripts incorporados ao arquivo.

### Roteiro de validação no Studio

- Teste a câmera depois de jogar, atravessar cada portal, sair da Montagem, concluir um duelo e renascer. Caminhe em mais de uma direção e gire a visão. Durante a exploração, o alvo de Workspace.CurrentCamera deve ser o Humanoid do personagem atual. A Montagem e a luta usam Scriptable somente durante a cena.

- Use F5 e aguarde o robô. Confira o logotipo, a câmera, as faíscas, os sons do preset e o contraste no celular em paisagem. Teste teclado, toque e controle. Tente andar ou abrir o Inventário antes de jogar. Teste os dois ajustes, entre e reinicie o personagem. O menu deve ficar fechado.
- Atravesse os dois portais e confira as placas, o alcance da interação e as colisões. As teclas 1, 2 e 4 e o direcional lateral não devem transportar o jogador. A partida PvP mantém sua transferência de servidor.
- Aproxime-se de uma pilha livre. Confira a indicação de E junto à sucata, a interação por toque ou controle e o desaparecimento do aviso durante a coleta. Teste a entrada de um segundo jogador no mesmo monte.
- Confira a barra de carga, os dois botões inferiores, os ícones laterais e o acesso à classificação. Verifique a leitura das cinco pilhas no Inventário, o saldo após venda, a barra de capacidade e o preço da próxima pá. Teste o fim da rolagem. Meça o desempenho no celular durante a entrada e o giro do robô.

- Verifique a chegada sem abertura automática. Abra cada painel sozinho e confira a cobertura da tela até a borda superior. Teste o acesso aos botões do Roblox, amplie uma peça e confira o nome do robô acima do piloto. Confirme que a Montagem sempre mostra o robô completo e que a impressora mostra a peça escolhida.
- Em experiência de teste com persistência ativa, confira a primeira escolha do nome, a reentrada, a recusa do filtro e a concessão de um único crédito por recibo. Não houve compra real nem acesso ao serviço de filtragem ao vivo na validação local.
- Confirme o kit inicial e as duas bancadas. Tente fabricar sem saldo, depois com saldo, repita o pedido e confira se o segundo não debita. Teste equipar no lado errado.
- Combine Marreta e Broca, troque uma por Pistão e reveze os lados. Observe o encaixe das peças no giro, na entrada, na guarda e no nocaute.
- Em Servidor e clientes, abra dois clientes, entre na fila nos dois e teste golpes, esquivas e abandono com atraso de rede. No Studio o pareamento é local.
- Em uma cópia publicada, interrompa a sala durante a apresentação e depois durante o replay. Confira os dois históricos. Teste a morte durante a espera e confirme que o jogador consegue continuar mesmo com falha no retorno. Acompanhe no MemoryStore o consumo e o tempo de busca com jogadores distribuídos entre servidores.
- Em uma cópia publicada, confira a reentrada depois de salvar e a transferência PvP. Confira o painel em celular físico e controle. Esses testes manuais não foram realizados nesta etapa.

## Manutenção

A fonte editável fica em src. Os parâmetros estão em src/ReplicatedStorage/Steel/Config.luau. Para sincronizar o jogo e validar os scripts, execute os comandos abaixo na raiz do projeto.

```powershell
lune run Ferramentas/Gerar
./Ferramentas/Validar.ps1
```

O gerador usa o place incluído como base para preservar o cenário. A opção --check confere o conteúdo sem escrever. O fluxo .github/workflows/validar.yml repete a validação no GitHub Actions. A execução local está em Resultados.txt.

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
