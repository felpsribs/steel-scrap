# Steel Scrap • Demonstração do MVP

Roteiro para apresentar a expansão aos sócios. A versão está na branch `feat/expansao-mvp-demo`. Nada foi publicado no Roblox nem enviado à `main`.

## Como abrir

1. Abra **Steel Scrap.rbxl** no Roblox Studio.
2. Aperte **F5** e clique em **JOGAR**.
3. Clique em **Mais → Demonstração → Entrar no perfil demo**.

O perfil demo é temporário. O perfil real fica guardado e volta em **Voltar ao perfil real** ou ao fechar o jogo. Tudo o que for feito no demo é descartado.

No Studio o modo demo já vem liberado. Em um servidor publicado ele fica desligado: só abre com `X.Demo.enabled=true`, em servidor privado e para os UserIds listados em `Expansao.luau`.

### Dois jogadores

Na aba **Test** do Studio, escolha **Server & Clients** com **2 Players** e inicie. Os dois clientes pareiam entre si em **JOGAR → PvP**. Também dá para desafiar o outro jogador diretamente na tela de PvP.

## Roteiro de 10 a 15 minutos

| Tempo | O que fazer | O que mostrar |
|---|---|---|
| 0:00 | Entre no jogo **antes** de abrir o demo. Cave um monte (E, depois Espaço no arco) | Começo de um jogador novo, missão no topo, mochila separada do estoque |
| 1:30 | Fale com **Seu Lata** e venda a mochila | Venda em NPC, crédito e XP subindo |
| 2:30 | **Mais → Demonstração → Entrar** e depois **Receber recursos** e **Subir 25 níveis** | Perfil temporário; o real não muda |
| 3:00 | Volte ao Seu Lata e melhore a ferramenta e a mochila | 10 ferramentas e 8 mochilas com requisitos |
| 4:00 | Vá ao terminal **Transporte** e viaje à **Oficina** | Transporte entre áreas |
| 4:30 | **Estação de Bots**: abra uma cápsula grátis, clique em **Levar** e desbloqueie uma habilidade | 12 modelos, 4 raridades, árvore de 10 habilidades |
| 6:00 | **Montar dois robôs** no menu de demonstração. Na bancada de Montagem, equipe o **Bastião** | Garagem com robôs nas vitrines, núcleo Térmico instalado |
| 7:00 | **Ir para o campeão** e **JOGAR → Campanha → Titã Ferrugem** | Liga, queimadura do núcleo, suprema e cinturão |
| 9:30 | Viaje à **Fábrica Abandonada** | Região aberta pelo cinturão e pelo nível |
| 10:00 | **Abrir todas as regiões** e visite Mercado, Complexo Militar e Metrópole | Quatro regiões novas, com NPCs e materiais próprios |
| 12:00 | **Iniciar Carga Perdida** e recolha uma caixa | Evento aberto ao servidor inteiro |
| 13:00 | Volte ao Ferro Velho, **Chamar o Colosso** e lute | Chefe cooperativo com vida dividida entre os jogadores |
| 14:00 | Com um segundo testador, **PvP casual** e depois **ranqueado** | Casual não altera a patente; o ranqueado altera |

Para uma apresentação curta, faça só as etapas de 0:00 a 1:30, 4:30, 7:00 e 10:00.

**Controles da luta:** WASD movimenta, os botões do mouse golpeiam, F defende, Espaço esquiva e segurar 1 ou 2 prepara o golpe forte. Com a barra em 100%, Q dispara a suprema do núcleo.

## O que está pronto

| Sistema | Situação | Observação |
|---|---|---|
| Níveis 1–200, XP e prêmios por nível | Funcional | Números provisórios |
| Mochila, estoque, depósito e venda em NPC | Funcional | A mochila vai para o estoque ao entrar na Oficina |
| 10 ferramentas e 8 mochilas | Funcional | As ferramentas 6 a 10 usam forma provisória |
| Bots: 12 modelos, cápsula, montagem, árvore, reset e reciclagem | Funcional | Corpos em geometria provisória |
| Garagem com até 5 robôs | Funcional | Na vitrine, só o primeiro usa o modelo completo |
| Peças novas e núcleos (6 elementais e o Dínamo) | Funcional | Peças novas em blocos provisórios sobre o chassi |
| Maestria de núcleo | Funcional | Nivelada no PvP |
| Campanha: 5 ligas, 31 rivais e cinturões | Funcional | Usa os chassis que já existiam |
| PvP casual, ranqueado e desafio direto | Funcional no Studio | A busca entre servidores publicados não foi testada |
| 8 patentes e títulos | Funcional | |
| Quatro regiões, NPCs, transporte, materiais e missões | Funcional | Cenários em geometria provisória |
| Tutorial em missões | Funcional | 18 principais e 13 secundárias |
| Evento Carga Perdida | Funcional | A cada 7 minutos, ou pelo menu demo |
| Chefe Colosso de Sucata | Funcional | A cada 15 minutos, ou pelo menu demo |
| Ascensão GEN I a V | Funcional | Exige nível 100 e o Cinturão Industrial |
| Torneio | Pendente | |
| Sobrevivência | Pendente | |
| Batalhas 2v2 | Pendente | |
| Clãs | Pendente | |
| Trocas entre jogadores | Pendente | |
| Temporadas | Pendente | |

## Balanceamento temporário

Todos os números de `Expansao.luau` são provisórios. Em `Config.luau`, também:

- **Refinaria:** a troca custava 5 sucatas e 12 CR, o que tornava os projetos diretos inúteis. Agora custa 11 sucatas e 65 CR.
- **Pistão e Quina:** Quina era um salto de dificuldade. Os atributos foram suavizados.
- **Combate × coleta:** repetir um rival rende mais que minerar na mesma faixa. Nos quatro últimos rivais o ganho se aproxima da mineração ou fica abaixo dela.
- **31 rivais:** atributos e prêmios seguem curvas por liga.
- **Núcleos:** em lutas simuladas, as médias de vitória vão de 42% (Dínamo) a 59% (Criogênico). Alguns confrontos diretos passam de 60%.
- **Robô pesado:** é o conjunto mais forte, com 65% de vitórias contra o veloz e o técnico.
- **Perna Propulsora:** venceu 69% das lutas simuladas e precisa de ajuste.
- **Ômega, último rival:** o piloto simulado venceu 5 de 10 lutas com o equipamento esperado.
- **Preços, chances das cápsulas, materiais e metas das missões.**

As cápsulas são compradas só com CR ganho no jogo. Vendê-las por Robux exigiria exibir as chances e conferir as regras do país do jogador.

## Testes

### No Roblox Studio, com o jogo rodando

Feitos em 24/12/2026 em uma cópia local do mapa, com um piloto automático nas lutas.

| O que foi testado | Resultado |
|---|---|
| Jogador novo: duas coletas certas, venda, duas missões e nível 3 | Funcionou |
| Viagem às quatro regiões e à Oficina | Funcionou |
| Evento Carga Perdida, com caixa recolhida | Funcionou |
| Luta contra o Colosso | Abriu, trocou golpes e registrou a saída. A derrota dele só foi testada em simulação |
| Bastião com núcleo Térmico contra o Titã Ferrugem | Vitória por 3 × 1, prêmio e maestria entregues |
| Fabricar e instalar o núcleo Elétrico | Funcionou |
| Abrir cápsula, levar um bot e desbloquear uma habilidade | Funcionou |
| Ascensão para GEN II | Funcionou |
| Morte e renascimento | Voltou ao Ferro Velho com a câmera normal |
| Entrar e sair do modo demo | O perfil real voltou com os mesmos créditos |
| PvP com dois clientes: casual | Sem mudança de patente |
| PvP com dois clientes: ranqueado | +16 e −16 pontos |
| PvP com dois clientes: convite e abandono | Vitória por W.O. |
| Celular Galaxy A06 no simulador, 800 × 360 | Menu, HUD, missões, ligas e luta legíveis |

O teste real encontrou problemas que as suítes não mostravam, já corrigidos:

- No Mercado e no Complexo Militar, a câmera chegava dentro da parede.
- As vitrines da Oficina ocupavam a memória dos modelos, e o campeão aparecia em blocos lisos.
- As lutas contra o Colosso continuavam abertas depois que o tempo dele acabava.

### Em simulação

As 22 suítes automáticas passaram. O registro está em [Resultados.txt](Resultados.txt). Elas cobrem migração de perfil, economia, bots, núcleos, ligas, regiões, demo e telas em cinco tamanhos.

### Ainda sem teste

- **Gravação do progresso em servidor publicado.** O arquivo local não tem DataStore. A migração dos perfis antigos passou apenas em simulação.
- **Busca de PvP entre servidores** e transporte para a sala reservada.
- **Celular físico e controle.**
- **Desempenho** com muitos jogadores.

## O que mudou

- **Progressão:** níveis 1 a 200, mochila separada do estoque, venda em NPC, ferramentas 6 a 10 e mochilas até a Cápsula Quântica.
- **Bots:** 12 modelos com árvore de habilidades. Eles ajudam na coleta e nunca alteram a força no combate.
- **Robôs:** garagem com até 5, peças novas e seis núcleos com efeito e suprema próprios.
- **Lutas:** 31 rivais em 5 ligas, PvP casual, ranqueado e por convite.
- **Mundo:** Fábrica Abandonada, Mercado Clandestino, Complexo Militar e Metrópole Tecnológica.
- **Eventos:** Carga Perdida e Colosso de Sucata.
- **Preservados:** Ferro Velho, Oficina, arena, robôs, animações, assets publicados e perfis antigos.

## Imagens

[Coleta](Arte/Expansao/Coleta.jpg) · [Oficina](Arte/Expansao/Oficina.jpg) · [Árvore do bot](Arte/Expansao/Bots.jpg) · [Mercado](Arte/Expansao/Mercado.jpg) · [Complexo Militar](Arte/Expansao/Militar.jpg) · [Metrópole](Arte/Expansao/Metropole.jpg) · [Campeão](Arte/Expansao/Campeao.jpg) · [Vitória](Arte/Expansao/Vitoria.jpg) · [Colosso](Arte/Expansao/Colosso.jpg) · [Carga Perdida](Arte/Expansao/CargaPerdida.jpg) · [Celular](Arte/Expansao/Celular.jpg) · [Luta no celular](Arte/Expansao/CelularLuta.jpg)
