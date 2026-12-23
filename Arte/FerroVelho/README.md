# Ferro Velho • Doca 09

![Quebra-Mar e a mesa de desmonte no cliente do Studio](Mesa.jpg)

## Percurso no Roblox Studio

As capturas JPG mostram o cliente em Q1. A cópia temporária Rota.rbxl usou o personagem do jogo e um controle local para caminhar até as posições de teste. O place principal não inclui esse controle.

| Trecho | Observação |
| --- | --- |
| [Chegada](Chegada.jpg) | O ramal da direita leva à oficina. A viseira ciano indica a direção da mesa. |
| [Corredor oeste](Escafandro.jpg) e [lateral da mesa](Lateral.jpg) | O corredor passa pela cabeça tombada e pelos cabos soltos da manopla. |
| [Cavar](Pilha.jpg) e [resultado](Escavacao.jpg) | A tecla E iniciou a escavação. Sem acertar o desafio, o jogador recebeu uma chapa oxidada e a pilha sumiu. |
| [Doca](Portal.jpg) e [volta](Volta.jpg) | Os avisos de proximidade funcionaram nos dois sentidos. Se a câmera estiver atrás da parede ao parar junto à saída da oficina, o cliente reenquadra a porta uma vez. |
| [Oficina](Oficina.jpg) e [retorno com uma chapa](Retorno.jpg) | Registro anterior ao ajuste de luz e câmera. A bolsa manteve o conteúdo durante as duas viagens. |

## Arte e construção

O RoDesigner gerou o [conceito do pátio](Patio.png), o [Quebra-Mar](QuebraMar.png), a [prancha de vistas](Prancha0.png) e o [detalhe da cabeça](Prancha1.png). Esses PNGs são referências de produção. O cenário jogável combina peças modeladas no Blender, estruturas nativas, materiais do Roblox e efeitos locais.

[Matrizes.blend](Matrizes.blend) contém as 12 formas reutilizáveis. O script [Fundicao.py](../../Ferramentas/Fundicao.py), executado na raiz com o Python do Blender 4.3, gera tanto o arquivo Blender quanto o módulo Matrizes.luau. A fonte de geração é o script. Salve mudanças manuais no Blender em outra cópia antes de regenerar.

O cliente constrói uma malha de tamanho fixo por forma e a compartilha entre as peças. São 157 aplicações e 19.516 triângulos de acabamento, sem incluir as estruturas nativas. Se faltar memória ou acesso à API, o volume simplificado do editor continua visível. O servidor mantém as colisões, a reserva das pilhas e a entrega de itens. A técnica de compartilhamento segue a [documentação de memória do EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh).

## Verificações

O [relatório local](../../Resultados.txt) inclui a navegação desde o nascimento, o acesso ao pórtico, 5.000 reposicionamentos, 9.720 linhas de visão, os minijogos, o inventário e as viagens simuladas. O teste no Studio foi local, com um cliente. A qualidade Q1 não mede o desempenho de um telefone físico. A publicação, as permissões de uma experiência publicada e sessões reais com vários dispositivos ficaram fora desse teste.
