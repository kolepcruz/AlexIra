# AlexIra

Indicador de Ira Desatada para paladinos no World of Warcraft: Forever 1.60.1. Mostra o selo cujo Eco está armazenado, de um a três acúmulos, com o tempo restante. As asas douradas brilham ao chegar a três.

## Como usar

1. Coloque a pasta `AlexIra` em `_forever_/Interface/AddOns/` e reinicie o cliente para carregar a versão, as texturas e os sons.
2. Abra `/alex` ou selecione **AlexIra** no painel de complementos. O atalho `/alexira` também abre o menu.
3. Clique no selo que quer configurar. Cada selo tem três menus de som independentes, um por acúmulo. Escolha entre 30 opções de som, com efeitos do jogo e sons como **Pato de borracha**, **Buzina de palhaço** e **Boing**, ou ative **Sem som**. Use **Testar** na linha de um acúmulo para ouvir a escolha e ver aquele estado do indicador.
4. Marque **Mover indicador** para arrastá-lo. As escolhas e a posição são salvas por personagem.
5. Em **Estilo do indicador**, escolha um painel com texto ou um dos três estilos ilustrados descritos abaixo. Nos painéis, ajuste **Opacidade do fundo** de **1** (mais transparente) a **10** (opaco). Use os botões **Testar** para conferir a aparência de cada acúmulo.
6. Marque **Mostrar timer de ataque branco** para ver o tempo até o próximo ataque com a arma da mão principal. Em **Barra de ataque branco** → **Mover barra**, arraste-a para a posição desejada. A posição **Livre** funciona com todos os estilos, mesmo sem um Eco ativo. Nos painéis com texto, você também pode escolher **Acima** ou **Abaixo**. A opção **Restaurar posição da barra** devolve a barra livre à posição inicial.
7. **Buff nativo no indicador** vem ligado. O painel principal usa o mesmo visor do WoW que atualiza o ícone, as stacks e o tempo do Eco no jogador. Para ativar o ícone pequeno no alto da tela, marque **Mostrar buff separado** em `/alex`. As mudanças do visor nativo são aplicadas fora de combate.
8. Em **Alerta de troca: acúmulos por selo**, escolha com quantos acúmulos cada selo avisa que é hora de trocar. O padrão é **1** para a Retidão e **3** para os outros.
9. Em **Volume dos alertas**, ajuste de **0%** (mudo) a **100%**, em passos de 20%. O controle vale para todos os selos e para **Testar**, e fica salvo por personagem.
10. Em **Language** (Idioma), ao lado de **Restaurar posição**, escolha **English**, **Español** ou **Português**. O padrão é inglês. A escolha vale para todos os personagens da conta e é aplicada ao recarregar a interface.
11. Em **Macro de troca de selos**, no fim de `/alex`, escolha até três selos em ordem para **Chefe**, **PvE** e **PvP**. Use **Pegar macro** e solte a macro numa barra de ações.

Por padrão, o alerta de proc do Choque Sagrado toca ao atingir três acúmulos. Os dois primeiros ficam em silêncio. O alerta reforçado combina o som nativo (SoundKit 23287) com um toque original mais audível. O menu também oferece o proc nativo sozinho. Os alertas usam o canal principal do WoW.

Os Ecos de Comando, Retidão, Sabedoria, Luz, Justiça e Fúria têm alertas independentes. O Eco fica visível até ser consumido ou expirar. Ao trocar o selo ativo, o contador continua mostrando o Eco que você armazenou.

O visor nativo mostra o Eco enquanto a aura estiver ativa, mesmo quando as stacks estão protegidas para o código do addon. Se o visor nativo estiver indisponível ou for desligado, o painel pode mostrar **Estimativa**. Os sons usam a leitura da aura quando disponível para o addon.

## Atualização 0.8.0

- **Alerta de troca por selo.** Ao alternar selos, o som de troca toca com um acúmulo de Retidão e três de Comando. Mude em **Alerta de troca: acúmulos por selo**. Se o selo estiver **Sem som** nesse acúmulo, toca o proc do Choque Sagrado.
- **Erros e esquivas.** O contador espera o resultado do golpe em vez de somar um acúmulo na hora, e aceita resultados que chegam junto com o golpe. A opção **Som de 3 sem espera** foi removida.
- **Em grupo**, só o Eco conta como acúmulo. Se o jogo esconder o Eco do addon, a contagem volta a ser uma estimativa e pode incluir um golpe que errou.
- **Selos de um golpe em grupo** ganham uma interrogação em vez do visto: o golpe foi dado, mas o addon não sabe se acertou. Confira o efeito no alvo.
- **Ícones.** Um ícone que o cliente ainda não carregou é tentado de novo. A macro com abertura diz qual selo mostrar, para não ficar sem ícone. Em combate, o selo ativo aparece também sem acúmulos quando o addon consegue saber que não há Eco.

## Atualização 0.7.0

Nova **macro de troca de selos** para a Ira Desatada. O AlexIra mantém a macro de personagem `AlexIraTwist`, um `/castsequence` com os selos do perfil na ordem escolhida. O primeiro selo do perfil é o selo para começar a luta: fora de combate, a macro lança esse selo, e com ele ativo segue a ordem. Assim, cada clique lança o selo para o qual você deve trocar. Aperte quando o indicador mostrar **Troque o selo**. O perfil é escolhido sozinho: **Chefe** em lutas contra chefes, **PvP** em campos de batalha, arenas e contra jogadores, e **PvE** no resto. A macro só muda fora de combate; em combate, ela segue a ordem que tinha. Lance os selos só por ela, ou a ordem se perde até o fim da luta. A macro não decide a hora da troca, porque não enxerga os acúmulos nem o tempo do golpe.

Os selos do Cruzado, da Sabedoria e da Luz só precisam de um golpe por luta, porque o efeito continua sendo renovado no alvo. Eles entram só na primeira volta; depois, a macro alterna os outros selos. Exemplo: com Comando, Cruzado e Retidão no perfil **Chefe**, comece a luta com o Comando. O primeiro clique em combate lança o Cruzado. Quando ele acerta o alvo, um som toca e o próximo selo da faixa pisca: troque. A sequência fica Cruzado, Retidão, Comando, Retidão, Comando... até o fim da luta. O som é o de três acúmulos do selo, ou o proc do Choque Sagrado para o Cruzado. A Justiça continua no ciclo. A macro com essa abertura pode mostrar o erro "feitiço não está pronto" no primeiro clique; é normal.

Abaixo do indicador, uma faixa mostra a sequência do perfil como uma pequena máquina de estados: o selo ativo tem borda dourada, o próximo que a macro vai lançar tem borda branca e pisca quando é hora de trocar (Eco com três, ou o golpe do Cruzado, da Sabedoria ou da Luz), e um ícone apagado no fim indica a volta ao primeiro selo do ciclo. Os selos de um golpe ganham um visto depois de acertar o alvo na luta. A faixa aparece em combate, com um selo da sequência ativo ou com `/alex` aberto, e pode ser desligada em **Mostrar a sequência abaixo do indicador**.

Correções da contagem estimada:

- Golpes contra alvos evadindo ou imunes, e golpes desviados, não contam mais como acerto.
- Um selo reaplicado em combate é reconhecido, então o addon percebe quando ele sai.
- No mundo aberto, quando outra pessoa também ataca o seu alvo, as reações dela não contam mais como suas.
- Os alertas de 1, 2 e 3 acúmulos voltam a tocar quando o Eco é gasto e montado de novo.
- O indicador mostra **Troque o selo** com três stacks mesmo quando a contagem nativa está protegida.
- O visor nativo volta a ser tentado algumas vezes quando falha, em vez de esperar um `/reload`.
- Passe o mouse sobre **Volume dos alertas** para ver se este cliente consegue baixar o volume dos sons do jogo.

## Atualização 0.6.0

O AlexIra agora fala inglês, espanhol e português, com inglês como padrão. Escolha o idioma em **Language**, ao lado de **Restaurar posição** em `/alex`; o addon oferece recarregar a interface para aplicar. Os nomes dos selos usam os do jogo quando o cliente está no mesmo idioma. Reinicie o cliente ao atualizar, pois o addon tem um arquivo novo.

## Atualização 0.5.3

Corrige o erro do visor nativo ao atualizar o Escudo Prismático. A barra de ataque branco agora pode ser arrastada e salva sua própria posição por personagem, inclusive nos estilos ilustrados.

## Atualização 0.5.2

O **Escudo Prismático** ganha asas em chamas atrás da arte ao chegar a três stacks. Com o escudo selecionado em `/alex`, abra **Estilo do indicador** → **Efeito com 3 stacks** para escolher asas em chamas, asas douradas ou ocultar o efeito. Use **Testar** na linha de três acúmulos para ver a prévia.

## Atualização 0.5.1

O **Escudo Prismático** mostra o ícone pequeno do selo ao centro. O escudo fica verde com uma stack, amarelo com duas e vermelho com três. Com o estilo selecionado, abra **Estilo do indicador** em `/alex` para ligar ou desligar o ícone e escolher entre as cores de semáforo e a paleta original.

## Atualização 0.5.0

Três estilos mostram as stacks só com arte e luz. A partir da 0.5.3, você pode usar a barra de ataque branco em posição **Livre** também nesses estilos.

- **Escudo Prismático** muda de cobre para azul e depois para dourado.
- **Farol Sagrado** começa tênue e ganha brilho e nitidez a cada stack.
- **Constelação do Juramento** acende uma estrela a cada stack.

Com **Buff nativo no indicador** ligado, o WoW controla as fases de luz a partir do Eco. Os alertas de som continuam configuráveis por selo e stack.

## Atualização 0.4.3

A barra de ataque branco aparece acima do indicador e está mais grossa. A posição e a espessura ficam salvas por personagem.

## Atualização 0.4.2

O AlexIra ganhou um controle próprio de volume em `/alex`. Os áudios incluídos no addon, como o reforço do proc, ficam mais altos em 100%. Os alertas continuam sujeitos ao volume principal do WoW.

## Atualização 0.4.1

Os seis estilos do indicador principal passam a usar a contagem nativa do buff, a mesma do ícone pequeno do AlexIra. O WoW atualiza o selo, as stacks e a duração pelo Eco do jogador.

## Atualização 0.4.0

O AlexIra prioriza a aura do jogador e também procura o Eco na lista de buffs. O alerta de três acúmulos perdou a espera adicional da estimativa. **Fênix Dourada** e **Martelo da Aurora** adicionam dois indicadores ilustrados.

## Atualização 0.3.5

O timer de ataque branco usa o evento do próprio jogador. O piscar indica a tentativa do ataque, que ainda pode errar ou ser aparada. Compare esse sinal com a aura do Eco para investigar diferenças na contagem em grupo.

## Atualização 0.3.4

Em grupo, dungeon ou raide, a contagem usa os eventos dos seus ataques brancos e da sua aura do Eco. O resultado de dano do alvo vem sem o nome do atacante e foi retirado desse cálculo. Quando a aura estiver protegida, o indicador segue em **Estimativa**, inclusive se um ataque seu errar.

## Atualização 0.3.3

O contador projeta as stacks a partir dos próprios ataques brancos, inclusive quando o alvo morre ou muda antes da resposta. A contagem é ajustada se a aura atualizada ou um erro inequívoco do golpe chegar depois. Leituras repetidas de um Eco antigo deixam a estimativa em andamento. Uma esquiva ou um aparo de Golpe Sagrado ou Julgamento pode aparecer junto do ataque branco, então a confirmação mantém os dois eventos separados.

## Atualizações 0.3.0 e 0.3.1

O contador acompanha a aplicação e a renovação de cada Eco mesmo quando o número de stacks está protegido. A troca de selo preserva a contagem do Eco antigo até o consumo e inicia o novo Eco assim que ele aparece. O modo **Simples** mostra ícone, número e duração. O **Relicário** acende três pedras lado a lado, e o **Vitral Sagrado** acende três painéis de baixo para cima.

A versão 0.3.1 adiciona o comando curto `/alex` para abrir as configurações.

## Atualização 0.2.1

O contador lê a aura do Eco também no evento do golpe e processa acertos utilizáveis sem a espera adicional de 180 ms. Se o cliente ocultar a aura, a velocidade da estimativa depende dos eventos de combate que ele disponibiliza. O fundo cinza ganhou um controle de opacidade salvo por personagem.

## Atualização 0.2.0

Seis botões de selo deixam os três alertas de cada um acessíveis. A versão adiciona novas opções de som, efeitos originais e asas douradas ao indicador. As configurações da versão anterior são mantidas, com o reforço aplicado aos alertas que já usavam o proc.
