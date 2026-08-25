class_name StoryContent
extends RefCounted

const STORY_STATE := preload("res://data/story_state.gd")

# O modo é sorteado ao iniciar cada duelo. Pesos privilegiam as duas regras mais
# acessíveis sem tornar Bola 10 e Par ou Ímpar raridades na campanha.
const STORY_MODE_WEIGHTS: Array[Dictionary] = [
	{"id":&"eight_ball", "weight":25.0},
	{"id":&"nine_ball", "weight":20.0},
	{"id":&"ten_ball", "weight":15.0},
	{"id":&"mode_61", "weight":25.0},
	{"id":&"odd_even", "weight":15.0},
]

# Conteúdo dos rivais 6–10 de cada distrito. São cenas autorais, não adaptações.
const EXTRA_INTROS: Array[String] = [
	"Esse giz pertenceu a Miguel Valença. Se reconheceu as iniciais, você não chegou por acaso.",
	"A quebra daquela final foi ensaiada durante semanas. A ordem das bolas entrega quem estava na sala.",
	"Encontrei uma fotografia sob o trilho esquerdo. Alguém tentou escondê-la sem desmontar a mesa.",
	"Três tabelas formam uma rota até a porta que não aparece na planta do bar.",
	"Antes das luzes morrerem, a jukebox repetiu quatro notas. Eu ainda escuto quando a casa fica vazia.",
	"O gerador deixou uma assinatura elétrica impossível de produzir por acidente.",
	"O terminal dois guardou as posições da branca depois que o placar foi declarado encerrado.",
	"O elevador desceu vazio às 02:17, mas voltou carregando uma credencial ativa.",
	"Alguém apagou uma coluna inteira das estatísticas. Eu reconstruí cada número.",
	"O camarote foi aberto por uma linha de código assinada por quem jurou nunca ter entrado aqui.",
	"Uma imagem sobreviveu dentro da jukebox. Nela, Miguel não foge: protege alguém.",
	"A fita sem rótulo contém uma combinação de bolas que funciona como chave.",
	"A ordem para cortar a transmissão veio de uma voz treinada para soar calma.",
	"Quatro batidas atravessam a música e abrem um arquivo que nenhum patrocinador deveria ver.",
	"Cinco tacos deixaram o depósito antes da final; apenas quatro voltaram.",
	"As luzes do terraço desenharam coordenadas na névoa. Miguel queria que alguém olhasse para cima.",
	"Medi a distância entre o gerador e a mesa. O álibi de Viktor não cabe nesses metros.",
	"A branca desaparecida voltou com uma marca de efeito que só uma pessoa desta casa ensinava.",
	"O nome foi escondido numa previsão do tempo. Parece absurdo até você ler as iniciais das nuvens.",
	"A sola junto ao painel era rara, feita para funcionários da Arena Eclipse.",
	"Esta ficha de aposta foi emitida depois do fechamento, quando o caixa já deveria estar morto.",
	"O crupiê recusou o envelope e pagou por isso com o emprego. Eu guardei o depoimento dele.",
	"O verdadeiro patrocinador tem um gesto: alinha moedas como bolas antes de mentir.",
	"A planta do cofre estava escondida no livro-caixa; alguém esperava que ele fosse encontrado.",
	"Os pagamentos formam uma sequência. Não compraram uma final: compraram ruas inteiras.",
	"Todas as câmeras desligadas apontam para o mesmo ponto cego atrás da tribuna.",
	"Usaram a tempestade como álibi. Naquela hora, o céu sobre a arena estava limpo.",
	"A Eclipse Norte não tem funcionários, apenas assinaturas e propriedades tomadas.",
	"O taco da final conserva uma impressão microscópica. A mão que o segurou não era de Miguel.",
	"Você trouxe cada testemunho até a minha mesa. Agora descobrirá por que eu precisava que a cidade acreditasse numa mentira.",
]

const EXTRA_STORY_BEATS: Array[String] = [
	"Amaro restaurou o giz e encontrou sob a camada azul a marca pessoal de Miguel. O objeto foi deixado como pedido de ajuda, não como confissão.",
	"Joana refez a abertura registrada. A formação só poderia ter sido montada antes da entrada do público, por alguém da organização.",
	"Kai ampliou a foto: Miguel conduz uma jovem testemunha para fora do salão enquanto seguranças fecham as saídas laterais.",
	"Tânia seguiu as três reflexões e encontrou a antiga passagem de serviço que liga o Veludo ao metrô do Cobalto.",
	"Mateo reconheceu nas quatro notas o código usado pelos técnicos da liga. A mensagem completa diz: 'terminal dois, treze segundos'.",
	"Íris provou que o corte foi comandado localmente. A energia do bairro nunca caiu; apenas os prédios ligados à liga ficaram escuros.",
	"Yuri recuperou o mapa da mesa. Depois do anúncio do campeão, alguém recolocou a nove e repetiu a tacada para as câmeras.",
	"Leandra cruzou o elevador com a credencial de Viktor. O cartão foi clonado, mas o original estava no Terraço Aurora.",
	"Nadir refez a coluna: nove partidas anteriores foram usadas para prever quem aceitaria dinheiro e quem precisaria ser ameaçado.",
	"Eva isolou a assinatura ECLIPSE-6. O código não pertence a uma pessoa; pertence ao conselho que controlava a arena.",
	"Álvaro revelou que Miguel retirou uma criança do corredor segundos antes do tumulto. A versão oficial transformou resgate em fuga.",
	"Felícia executou a combinação e abriu um áudio bruto. Nele, Viktor implora por mais uma noite antes da demolição.",
	"Simão identificou a voz do advogado do Meridian. Ele ordena que o vídeo seja cortado antes de mencionar uma empresa chamada Eclipse Norte.",
	"Jamila separou as batidas da bateria e encontrou a chave do arquivo financeiro. O pagamento antecede o apagão em seis meses.",
	"Pietro rastreou o quinto taco até o Terraço Aurora. Era de Miguel e foi usado para gravar uma mensagem na própria sola.",
	"Nuno projetou as coordenadas sobre a cidade. Elas marcam clubes endividados que a Eclipse Norte tentou comprar depois do escândalo.",
	"Luísa demonstrou que Viktor não poderia alcançar o gerador no horário registrado. Alguém fabricou o trajeto para incriminá-lo também.",
	"Kenzo reconheceu o efeito: Miguel ensinou a técnica a Mara Crown quando os dois ainda eram parceiros de treino.",
	"Samir leu as iniciais e encontrou o nome de cinco testemunhas escondidas. Todas perderam trabalho ou patrocínio depois da final.",
	"Freya comparou a sola às botas da equipe de Mara. A marca prova acesso, mas ainda não prova quem deu a ordem.",
	"Valentim mostrou que a aposta tardia não buscava dinheiro. Ela transferia o direito de compra da arena se o circuito fosse suspenso.",
	"Andreia gravou o depoimento do crupiê: Mara prometeu salvar os clubes, mas exigiu silêncio sobre a empresa de fachada.",
	"Carlos observou o mesmo gesto em vídeos do conselho. Mara alinhava seis moedas antes de cada votação sobre as dívidas.",
	"Diana abriu o cofre e encontrou cartas de despejo já assinadas. O apagão era a etapa final de um plano imobiliário.",
	"Soren recompôs os pagamentos. Viktor aceitou encobrir a fraude para impedir uma demolição imediata; Mara usou a concessão para tomar o circuito inteiro.",
	"Nia ligou os vetores das câmeras e encontrou o ponto onde Miguel gravou uma cópia independente da final.",
	"Pavel desmontou o álibi climático e localizou o veículo de Mara chegando onze minutos antes do corte.",
	"Amina abriu os registros da Eclipse Norte. Os beneficiários finais são Mara e dois conselheiros já afastados pelas próprias testemunhas.",
	"Ren comparou a impressão do taco com fotos públicas. Mara executou a tacada forjada enquanto o salão estava vazio.",
	"Mara admite ter planejado o apagão, alterado o placar e culpado Miguel. Diz que destruir reputações foi o preço para manter a arena sob seu controle.",
]

const EXTRA_REVEALS: Array[String] = [
	"O giz não acusa Miguel; aponta para Joana e para a formação original da abertura.",
	"A ordem das bolas prova preparação interna. Kai tem a imagem de quem tentou impedir o plano.",
	"Miguel saiu protegendo uma testemunha. Tânia conhece a passagem usada naquela fuga.",
	"A passagem termina no Cobalto. Mateo sabe decifrar a mensagem deixada para os técnicos.",
	"A mensagem é clara: terminal dois, treze segundos. Maya abrirá o subsolo quando o distrito estiver vencido.",
	"O bairro nunca perdeu energia. Yuri preservou a mesa digital manipulada depois do encerramento.",
	"A repetição da tacada fabricou o vídeo oficial. Leandra rastreou a credencial usada no elevador.",
	"O cartão de Viktor foi clonado. Nadir sabe por que certos jogadores foram escolhidos como alvos.",
	"A planilha era um mapa de vulnerabilidades. Eva encontrou o grupo que a encomendou.",
	"ECLIPSE-6 liga o conselho à Galeria Retrô. Otávio ainda guarda a gravação que eles não conseguiram cortar.",
	"A imagem absolve a fuga de Miguel. Felícia consegue abrir o áudio escondido na fita.",
	"Viktor temia a demolição, mas outra voz comandava. Simão reconheceu quem falava pelo Meridian.",
	"A voz menciona Eclipse Norte. Jamila possui a chave sonora do primeiro pagamento.",
	"O dinheiro começou muito antes da final. Pietro sabe onde foi parar o taco de Miguel.",
	"A mensagem na sola aponta para o Terraço Aurora. Ícaro espera a história inteira, não apenas suspeitas.",
	"Os clubes eram o alvo. Luísa pode quebrar o álibi que protege o verdadeiro operador.",
	"Viktor também foi enquadrado. Kenzo identificou quem aprendeu o efeito deixado na branca.",
	"Mara conhecia a técnica. Samir preservou os nomes de quem ela pressionou.",
	"As cinco testemunhas ligam o plano ao Meridian. Freya tem a prova física do acesso à arena.",
	"A sola pertence à equipe de Mara. Elena pode abrir o caminho financeiro sem colocar os antigos funcionários em risco.",
	"A ficha transferia a arena. Andreia guardou a voz de quem recusou participar.",
	"O depoimento descreve Mara e sua promessa. Carlos reconhece o gesto que confirma a identidade.",
	"As seis moedas eram sua assinatura. Diana possui a planta do cofre onde o plano completo foi escondido.",
	"As cartas mostram que a cidade seria despejada clube por clube. Soren consegue seguir cada pagamento.",
	"Viktor cedeu; Mara tomou o controle. A Arena Eclipse é o único lugar onde o registro pode ser transmitido inteiro.",
	"A cópia de Miguel está no ponto cego. Pavel sabe desmontar o último álibi público de Mara.",
	"O veículo estava na arena. Amina pode ligar a chegada à empresa que recebeu os imóveis.",
	"A Eclipse Norte termina em Mara. Ren possui a impressão que a coloca diante da mesa adulterada.",
	"A mão é de Mara Crown. Ela aguarda a última partida porque acredita que ninguém vencerá carregando toda a verdade.",
	"A transmissão está aberta. A cidade viu sua confissão, Miguel saiu do esconderijo e o circuito pode voltar sem dono oculto.",
]

# Duas respostas exclusivas do jogador para cada um dos 60 encontros.
const PLAYER_RESPONSES: Array[Array] = [
	["Miguel me ensinou que a mesa registra aquilo que as pessoas tentam esquecer.", "Não quero um culpado fácil; quero a primeira verdade que resista à luz."],
	["Eu vi o medo quando mencionei o apagão. Você viu mais do que contou a Dante.", "Mostre o caminho do carro e eu assumo o risco de segui-lo."],
	["Uma tacada depois do encerramento não é treino; é fabricação de resultado.", "Dê-me o horário completo e eu descubro quem ainda jogava no escuro."],
	["Símbolos não confessam, mas mãos deixam hábitos.", "Se a marca voltou a aparecer, ela pode ligar esta mesa ao próximo distrito."],
	["Não atravessei o bairro para colecionar rumores.", "Vou vencer os dez. Depois, essa chave não ficará escondida outra vez."],
	["Reconheço as iniciais. Reconhecer não significa aceitar a versão oficial.", "Limpe o giz; quero saber o que Miguel tentou dizer sem usar palavras."],
	["A posição inicial é uma testemunha que ninguém consegue intimidar.", "Monte a quebra verdadeira e veremos quem precisava chegar antes do público."],
	["Se esconderam a foto na mesa, esperavam que apenas um jogador a encontrasse.", "Amplie cada sombra. Miguel pode ter saído por um motivo diferente do que disseram."],
	["Uma saída secreta transforma fuga em rota planejada.", "Mostre as três tabelas. Eu sigo o caminho até onde a cidade tentou fechar os olhos."],
	["Quatro notas sobreviveram a sete anos de silêncio.", "Toque a sequência inteira; depois desta partida, o Cobalto terá de nos ouvir."],
	["Treze segundos bastam para roubar um placar, não para apagar todos os rastros.", "Abra os registros. Quero separar falha técnica de decisão humana."],
	["O taco modificado nunca entrou na final, então servia a outra encenação.", "Entregue a ficha apagada. Um reserva também pode carregar a chave do plano."],
	["Quem desligou as câmeras sabia onde cada uma deixava de enxergar.", "Cruze os horários comigo; a ausência certa pode valer mais que uma imagem."],
	["Defesa não é covardia quando compra tempo para uma testemunha.", "Repita exatamente o que ouviu. Não vou completar a frase por conveniência."],
	["Código tem autoria mesmo quando o nome é removido.", "Liberte o arquivo e deixaremos os dados apontarem o próximo passo."],
	["Se o bairro continuou iluminado, chamaram sabotagem de acidente para encerrar perguntas.", "Mostre a assinatura elétrica. Quero uma prova que o conselho não possa reescrever."],
	["Recolocar a nove mudou mais que uma tacada; mudou a memória de uma cidade.", "Recupere as posições. A geometria vai desmentir o vídeo oficial."],
	["Um elevador vazio ainda transporta a decisão de quem o chamou.", "Siga a credencial, não o rosto. Cartões clonados também têm origem."],
	["Eles transformaram estatística em lista de pessoas vulneráveis.", "Reconstrua a coluna. Cada nome merece deixar de ser apenas um número."],
	["ECLIPSE-6 soa como grupo, não como herói solitário.", "Abra o camarote. Se seis decidiram, seis deixaram rastros diferentes."],
	["Uma final pode ser adulterada; a mesa que a presenciou não esquece o corte.", "Mostre o quadro anterior ao placar falso. Quero entender o que foi tirado de todos."],
	["O anel liga o Meridian à cena, mas não prova quem deu a ordem.", "Guarde o julgamento. Primeiro seguiremos o reflexo até a pessoa certa."],
	["Uma bola recolocada precisa de mãos, tempo e uma câmera obediente.", "Amplie o replay. Quero enxergar quem acreditou estar fora do quadro."],
	["A música cobriu a conversa, mas também preservou sua cadência.", "Separe a voz do medo. Eu preciso saber quem mandava e quem apenas cedeu."],
	["Coordenadas são uma promessa de que a investigação continua.", "Restaure o trecho final. O Terraço Aurora não poderá nos receber com meias verdades."],
	["Se Miguel salvou alguém, a história oficial foi construída para inverter coragem e culpa.", "Mostre a imagem completa. Quero devolver o gesto a quem o realizou."],
	["Viktor implora por uma noite, não por uma vitória.", "Abra o áudio bruto. A diferença entre desespero e conspiração importa."],
	["Uma voz calma pode ordenar coisas cruéis sem elevar o tom.", "Identifique o sotaque, mas não condene uma cidade inteira por ele."],
	["O ritmo escondeu dinheiro onde investigadores procuravam palavras.", "Use as quatro batidas. Quero ver quando o plano começou de verdade."],
	["Um taco ausente liga jogador, oficina e destino.", "Siga a peça, Pietro. Objetos viajam por rotas que mentiras não conseguem controlar."],
	["Miguel treinava posição para proteger o futuro, não para desaparecer dele.", "Se deixou um mapa, esperava que alguém terminasse o percurso."],
	["O gerador aceso transforma o apagão num palco.", "Diga quem tinha a chave e eu perguntarei quem escreveu o roteiro."],
	["Nomes escondidos em ângulos ainda pertencem a pessoas reais.", "Decodifique o primeiro. Eu não exponho os demais antes de poder protegê-los."],
	["A postura canhota estreita a lista, mas não substitui prova.", "Compare treino e filmagem. Quero certeza antes de pronunciar o nome."],
	["Uma reunião secreta pode ser armadilha ou pedido de socorro.", "Entregue o bilhete. Elena terá a chance de explicar antes do confronto."],
	["Comprar clubes depois de destruí-los é o motivo que faltava.", "Projete as coordenadas. Quero ver o tamanho real do que estava em jogo."],
	["Metros e segundos não aceitam suborno.", "Refaça o trajeto. Se Viktor foi enquadrado, a culpa muda de lugar."],
	["Reconheço a técnica de Miguel, mas também lembro a quem ela foi ensinada.", "Mostre a marca completa. Um aluno pode ter usado a lição contra o mestre."],
	["Cinco testemunhas não são peças; são pessoas que viveram com a ameaça.", "Dê-me apenas o necessário para protegê-las e avançar."],
	["A sola coloca uma equipe no painel, não uma ordem na boca de alguém.", "Leve a prova ao Meridian. O dinheiro pode completar o que o couro começou."],
	["O Meridian financiava sonhos antes de financiar silêncio.", "Quero saber quando proteção virou controle e quem atravessou essa linha."],
	["Admitir participação não apaga o dano, mas impede que a mentira continue inteira.", "Conte a aposta sem se poupar. Jade decidirá se sua página confirma o resto."],
	["Roubar a prova foi crime ou foi a única forma de impedir outro crime.", "Abra a página. Depois julgamos o método com todos os fatos sobre a mesa."],
	["Pagar a dívida da arena explica o medo, não justifica destruir Miguel.", "Mostre os valores. Quero descobrir quem transformou resgate em domínio."],
	["Uma mão guiada ainda escolhe não largar a caneta.", "Diga de quem era. Viktor também terá de responder pelo que aceitou."],
	["A ficha não vale dinheiro; vale a posse de tudo que cercava a mesa.", "Mostre a data. Se emitiram depois do fechamento, alguém já celebrava o golpe."],
	["Recusar o envelope custou um emprego e preservou uma testemunha.", "Eu ouvirei o depoimento sem pedir que ele reviva mais do que o necessário."],
	["Gestos repetidos traem quem acredita controlar a própria imagem.", "Mostre as gravações. Quero reconhecer Mara antes que outra pessoa seja culpada."],
	["Um cofre com planta escondida foi preparado para ser aberto no momento certo.", "Abra-o, Diana. Talvez Miguel tenha planejado nossa chegada durante todos estes anos."],
	["Comprar ruas inteiras explica por que tantos foram silenciados ao mesmo tempo.", "Siga a sequência até a Arena Eclipse. A cidade merece saber o preço de sua noite."],
	["Salvar paredes não autorizava Viktor a sacrificar nomes.", "Ele terá a oportunidade de confessar diante da mesma mesa que tentou preservar."],
	["Congelar a conta manteve a prova viva, mas também manteve você em perigo.", "Entregue apenas o código. Eu carrego o restante até o fim."],
	["Uma porta aberta por medo ainda permitiu que o plano acontecesse.", "Não preciso que se perdoe agora. Preciso que diga quem passou por ela."],
	["Reunir a cidade é mais difícil do que vencer uma final.", "Se eles confiaram em você, vou jogar para merecer essa confiança também."],
	["Miguel estar vivo muda minha esperança, não muda a responsabilidade de vocês.", "Mostre onde guardou a cópia. A verdade só vale se puder ser ouvida."],
	["O ponto cego era o único lugar onde a câmera podia testemunhar sem ser vista.", "Recupere a gravação. Cada vetor finalmente terá voz."],
	["Uma tempestade inventada é um álibi frágil para quem esqueceu de olhar o céu.", "Traga o registro e o horário do veículo. Mara ficará sem distância para esconder-se."],
	["Empresa sem pessoas é apenas uma máscara com conta bancária.", "Retire a última camada. Quero os beneficiários, não outro nome de fachada."],
	["A impressão não conta intenção, mas coloca a mão certa no taco certo.", "Compare sem pressa. Esta é a prova que não podemos errar."],
	["Você confundiu preservar a arena com possuir todos que a amavam.", "Esta partida não decide se a verdade existe. Decide se você conseguirá impedi-la de sair."],
]

const CHALLENGE_PATTERNS: Array[String] = [
	"A pista muda de mãos quando a última bola parar. Vença e leve o que preservei.",
	"Pressa vira confissão. Mostre na mesa que consegue sustentar sua versão.",
	"Não entrego provas por curiosidade. A vitória é o compromisso que esta casa exige.",
	"Nada de discurso depois do giz. Primeiro jogamos; depois você recebe a próxima parte.",
	"A verdade seguinte custa uma vitória. Perder não encerra a busca, mas também não abre a porta.",
	"Quero saber se você mantém a coragem quando a mesa deixa de colaborar.",
	"O próximo fragmento será decidido aqui. Cada erro também revela uma intenção.",
	"Nesta casa, depoimento vem depois da partida. Não existe caminho mais fácil.",
	"Você trouxe perguntas. Agora mostre que consegue carregar as respostas.",
	"Fechamos este trecho na mesa. Vença e a próxima porta deixa de ser segredo.",
]

const LOSS_PATTERNS: Array[String] = [
	"%s recolhe o giz. A pista permanece em %s até você controlar a mesa, não a raiva.",
	"%s vence e guarda o fragmento. Em %s, insistência só vale quando aprende com a derrota.",
	"A noite fica com %s. Volte a %s quando conseguir transformar dúvida em decisão.",
	"%s não entrega a prova. %s ainda exige uma partida mais lúcida.",
	"A sequência termina antes da revelação. %s espera sua revanche em %s.",
	"%s fecha o arquivo. Derrotas também falam; escute esta antes de voltar a %s.",
	"O capítulo não avança. %s mantém a pista protegida dentro de %s.",
	"%s venceu sem precisar esconder nada. Reorganize seu plano antes de retornar a %s.",
	"A mesa favoreceu %s. Em %s, coragem sem precisão não abre portas.",
	"%s encerra a partida, não a investigação. %s continuará aqui para a próxima tentativa.",
]

# Função narrativa e relações dos 60 IDs existentes. Os índices são os IDs
# n00...n59; nomes apresentados podem mudar sem quebrar saves ou referências.
const NPC_ROLES: Array[String] = [
	"antigo parceiro de Miguel", "testemunha do estacionamento", "técnico do placar", "artista que restaurou a mesa", "guardião da carta de Miguel",
	"analista das apostas", "corredor do circuito clandestino", "contadora de um agiota", "jogador coagido", "operadora do livro de apostas",
	"árbitro afastado", "agente de jogadores", "profissional que recusou dinheiro", "músico da liga", "estatístico do circuito",
	"antigo treinador de Miguel", "testemunha do gerador", "arquivista de depoimentos", "especialista na tacada forjada", "mensageiro de Miguel",
	"herdeira do Meridian", "apostador arrependido", "guardiã do livro-caixa", "contador das dívidas", "negociadora do conselho",
	"diretor que cedeu à pressão", "auditora das contas", "segurança da final", "porta-voz dos jogadores", "campeã da partida anulada",
	"restaurador do giz de Miguel", "especialista na abertura original", "fotógrafo da noite da final", "guia da passagem de serviço", "musicista que recebeu a primeira mensagem",
	"técnica do gerador clandestino", "operador do terminal adulterado", "responsável pelo elevador", "analista das partidas suspeitas", "autora do código do camarote",
	"testemunha protegida por Miguel", "restauradora do áudio", "advogado que reconheceu a ordem", "percussionista do arquivo financeiro", "colecionador do taco desaparecido",
	"cartógrafo dos clubes ameaçados", "perita no álibi de Viktor", "ex-aluno de Miguel", "protetor das testemunhas", "perita da prova física",
	"caixa da aposta tardia", "crupiê que recusou o envelope", "analista dos gestos do mandante", "arquiteta do cofre", "rastreador dos pagamentos",
	"reconstrutora das câmeras", "investigador do falso temporal", "auditora da empresa de fachada", "perito da impressão no taco", "operadora da última mesa",
]

const NPC_PRESENTATIONS: Array[String] = [
	"masculina","feminina","masculina","feminina","masculina", "feminina","masculina","feminina","masculina","feminina",
	"masculina","feminina","masculina","feminina","masculina", "masculina","feminina","masculina","feminina","masculina",
	"feminina","masculina","feminina","masculina","feminina", "masculina","feminina","masculina","masculina","feminina",
	"masculina","feminina","masculina","feminina","masculina", "feminina","masculina","feminina","masculina","feminina",
	"masculina","feminina","masculina","feminina","masculina", "masculina","feminina","masculina","masculina","feminina",
	"masculina","feminina","masculina","feminina","masculina", "feminina","masculina","feminina","masculina","feminina",
]

const NPC_RELATIONS: Array[Array] = [
	["n01","n30"],["n00","n02"],["n01","n03","n31"],["n02","n04"],["n03","n34"],
	["n06","n35"],["n05","n07"],["n06","n08","n36"],["n07","n09"],["n08","n39"],
	["n11","n40"],["n10","n12"],["n11","n13","n41"],["n12","n14"],["n13","n44"],
	["n16","n45"],["n15","n17"],["n16","n18","n46"],["n17","n19"],["n18","n49"],
	["n21","n50"],["n20","n22"],["n21","n23","n51"],["n22","n24"],["n23","n54"],
	["n26","n55"],["n25","n27"],["n26","n28","n56"],["n27","n29"],["n28","n59"],
	["n00","n31"],["n02","n30","n32"],["n31","n33"],["n32","n34"],["n04","n33","n35"],
	["n05","n36"],["n07","n35","n37"],["n36","n38"],["n37","n39"],["n09","n38","n40"],
	["n10","n41"],["n12","n40","n42"],["n41","n43"],["n42","n44"],["n14","n43","n45"],
	["n15","n46"],["n17","n45","n47"],["n46","n48"],["n47","n49"],["n19","n48","n50"],
	["n20","n51"],["n22","n50","n52"],["n51","n53"],["n52","n54"],["n24","n53","n55"],
	["n25","n56"],["n27","n55","n57"],["n56","n58"],["n57","n59"],["n29","n58"],
]

const STORY_OVERRIDES := {
	4: {"story":"Miguel me entregou uma carta para você e pediu que eu decidisse se algum dia estaria pronto para lê-la. Não pediu perdão; pediu que você desconfiasse da versão mais confortável.", "reveal":"A carta menciona apostas anormalmente altas contra Miguel poucas horas antes da final."},
	9: {"intro":"O submundo não abre portas para curiosos. Escolha como pretende entrar — e aceite que alguém lembrará disso.", "story":"As apostas contra Miguel não buscavam apenas lucro. Eram garantias sobre dívidas de clubes e carreiras de jogadores pressionados.", "reveal":"A mesma conta apostou contra outros três profissionais antes de suas derrotas suspeitas."},
	14: {"story":"As estatísticas mostram um padrão: quem recusava manipular resultados perdia patrocínio; quem aceitava recebia uma carreira fabricada.", "reveal":"O circuito profissional tratava jogadores como ativos. A próxima lista contém testemunhas, cúmplices e vítimas misturados."},
	19: {"story":"Tenho quatro versões da noite. Nenhuma é inteiramente falsa. Uma protege Miguel; outra protege uma criança; duas protegem quem as contou.", "reveal":"Miguel não fugiu depois da partida. Ele conduziu uma testemunha pela passagem de serviço e mentiu para a própria família para ocultá-la."},
	24: {"story":"Miguel descobriu o esquema, mas negociou tempo com o conselho. Para proteger algumas pessoas, deixou outras sem aviso. Isso também faz parte da verdade.", "reveal":"A empresa de fachada planejou destruir a credibilidade de Miguel; Miguel respondeu escondendo provas e escolhendo sozinho quem poderia conhecê-las."},
	29: {"story":"Fui declarada campeã de uma final que não terminou. Miguel me salvou e depois exigiu meu silêncio. Ele tinha motivos — e não tinha o direito de decidir minha vida.", "reveal":"Miguel está vivo. A cópia da final e o caminho até ele estão divididos entre os cinco últimos guardiões da arena."},
	34: {"story":"A caligrafia é de Miguel. A última linha foi escrita para você: 'Se vier me procurar, não venha para me absolver.'", "reveal":"A carta confirma as apostas e mostra que Miguel sabia do risco antes de aceitar jogar."},
	39: {"story":"Entrei no circuito para pagar uma dívida. Vi jogadores aceitarem, recusarem, fingirem aceitar e denunciarem. Todos pagaram algum preço.", "reveal":"O convite clandestino leva ao agente que selecionava profissionais vulneráveis."},
	44: {"story":"No áudio, Miguel admite que reteve uma prova para retirar uma testemunha da cidade. A pausa seguinte é longa demais para ser inocência.", "reveal":"A memória de Miguel contradiz o registro, mas o registro também foi editado. As duas versões precisam ser preservadas."},
	49: {"story":"Minha prova coloca a equipe do mandante na arena. Publicá-la agora expõe duas testemunhas que Miguel escondeu durante anos.", "reveal":"A conspiração usou a proteção de Miguel como prova de fuga. O mesmo ato salvou pessoas e destruiu sua família."},
	54: {"story":"Os pagamentos chegam ao conselho, aos patrocinadores e ao homem que forjou a tacada. Há também um depósito autorizado por Miguel — dinheiro usado para retirar testemunhas.", "reveal":"Miguel aceitou dinheiro do esquema, não para enriquecer, mas sem registrar a origem. Essa escolha permitiu que o tratassem como participante."},
	59: {"intro":"Miguel espera atrás desta mesa. Antes de vê-lo, decida que tipo de verdade você é capaz de carregar.", "story":"A partida foi manipulada para destruir Miguel como denunciante. Ele salvou pessoas, mentiu, aceitou dinheiro sujo para escondê-las e deixou você crescer com a pior versão dele.", "reveal":"As provas estão completas. Miguel está vivo. Descobrir a verdade terminou; agora começa a decisão sobre o que fazer com ela."},
}

const STORY_CHOICES := {
	"n04": {"prompt":"O que fazer com a primeira carta de Miguel?", "options":[
		{"id":"keep_letter","text":"Guardar a carta e investigar em silêncio","effects":{"flags":["kept_miguel_letter"],"items":["carta_de_miguel"],"relationships":{"n04":{"trust":2}}}},
		{"id":"share_letter","text":"Mostrar a carta a Dante e Lia","effects":{"flags":["shared_miguel_letter"],"relationships":{"n00":{"trust":1},"n01":{"trust":1}}}},
		{"id":"publish_letter","text":"Publicar a carta para atrair respostas","effects":{"flags":["published_miguel_letter"],"relationships":{"n04":{"hostility":1},"n30":{"respect":1}}}},
	]},
	"n09": {"prompt":"Como entrar no circuito clandestino?", "options":[
		{"id":"accept","text":"Aceitar a partida e o pagamento","effects":{"flags":["entered_underworld","accepted_dirty_money"],"relationships":{"n09":{"respect":2},"n35":{"trust":-1}}}},
		{"id":"refuse","text":"Recusar e investigar de fora","effects":{"flags":["refused_underworld"],"relationships":{"n05":{"trust":1},"n09":{"respect":-1}}}},
		{"id":"infiltrate","text":"Fingir aceitar para investigar","effects":{"flags":["entered_underworld","infiltrated_underworld"],"items":["ficha_clandestina"],"relationships":{"n09":{"trust":1},"n39":{"respect":2}}}},
		{"id":"report","text":"Entregar o convite a uma testemunha segura","effects":{"flags":["reported_betting_scheme"],"relationships":{"n35":{"trust":2},"n09":{"hostility":2}}}},
	]},
	"n14": {"prompt":"Quem deve receber a lista de profissionais pressionados?", "options":[
		{"id":"players","text":"Entregar aos próprios jogadores","effects":{"flags":["trusted_players"],"relationships":{"n12":{"trust":2},"n28":{"respect":1}}}},
		{"id":"press","text":"Entregar à imprensa","effects":{"flags":["trusted_press"],"relationships":{"n11":{"hostility":1},"n40":{"respect":2}}}},
		{"id":"hold","text":"Guardar até reunir provas melhores","effects":{"flags":["held_professional_list"],"items":["lista_profissionais"],"relationships":{"n14":{"trust":2}}}},
	]},
	"n19": {"prompt":"Como tratar testemunhos que se contradizem?", "options":[
		{"id":"preserve_all","text":"Preservar todas as versões","effects":{"flags":["preserved_testimonies"],"items":["quatro_testemunhos"],"relationships":{"n17":{"trust":2},"n19":{"trust":2}}}},
		{"id":"choose_miguel","text":"Priorizar a versão que inocenta Miguel","effects":{"flags":["favored_miguel_version"],"relationships":{"n19":{"respect":-1},"n45":{"trust":-1}}}},
		{"id":"confront","text":"Confrontar cada testemunha com as diferenças","effects":{"flags":["confronted_witnesses"],"relationships":{"n17":{"fear":1},"n46":{"respect":2}}}},
	]},
	"n24": {"prompt":"A prova revela um erro grave de Miguel. O que fazer agora?", "options":[
		{"id":"protect_witnesses","text":"Ocultar nomes até proteger as testemunhas","effects":{"flags":["protected_witnesses"],"relationships":{"n24":{"trust":2},"n48":{"trust":2}}}},
		{"id":"expose_everything","text":"Revelar a prova completa imediatamente","effects":{"flags":["exposed_miguel_early"],"relationships":{"n24":{"respect":1},"n48":{"hostility":2}}}},
		{"id":"trade_proof","text":"Usar a prova para pressionar o conselho","effects":{"flags":["used_proof_as_leverage"],"relationships":{"n24":{"respect":2},"n54":{"trust":-1}}}},
	]},
	"n34": {"prompt":"Miguel pede que você não tente absolvê-lo. Como responder?", "options":[
		{"id":"accept_complexity","text":"Investigar também os erros dele","effects":{"flags":["faced_miguel_honestly"],"relationships":{"n34":{"trust":2}}}},
		{"id":"clear_name","text":"Focar apenas em limpar o nome dele","effects":{"flags":["focused_on_innocence"],"relationships":{"n34":{"respect":-1}}}},
	]},
	"n39": {"prompt":"Uma dívida de jogador pode abrir a próxima porta.", "options":[
		{"id":"pay_debt","text":"Quitar a dívida sem exigir lealdade","effects":{"flags":["helped_indebted_player"],"relationships":{"n38":{"trust":2},"n39":{"trust":2}}}},
		{"id":"demand_info","text":"Trocar ajuda por informação","effects":{"flags":["traded_help_for_information"],"relationships":{"n39":{"respect":1},"n38":{"hostility":1}}}},
		{"id":"walk_away","text":"Não alimentar o sistema de dívidas","effects":{"flags":["refused_debt_game"],"relationships":{"n35":{"respect":1}}}},
	]},
	"n44": {"prompt":"O áudio incrimina Miguel e também prova que ele salvou alguém.", "options":[
		{"id":"keep_complete","text":"Manter o áudio completo e sem edição","effects":{"flags":["preserved_complete_audio"],"items":["audio_integral"],"relationships":{"n44":{"trust":2}}}},
		{"id":"cut_confession","text":"Separar apenas a parte que ajuda Miguel","effects":{"flags":["edited_miguel_audio"],"relationships":{"n42":{"hostility":1},"n44":{"trust":-2}}}},
	]},
	"n49": {"prompt":"Publicar a prova agora colocaria testemunhas em risco.", "options":[
		{"id":"delay_release","text":"Esperar até todas estarem seguras","effects":{"flags":["protected_witnesses"],"relationships":{"n48":{"trust":2},"n49":{"trust":2}}}},
		{"id":"release_now","text":"Publicar antes que a prova desapareça","effects":{"flags":["released_risky_proof"],"relationships":{"n49":{"respect":1},"n48":{"fear":2}}}},
	]},
	"n54": {"prompt":"O conselho oferece acesso em troca de uma parte da prova.", "options":[
		{"id":"refuse_deal","text":"Recusar e assumir o risco público","effects":{"flags":["sacrificed_reputation"],"relationships":{"n54":{"respect":2},"n25":{"trust":1}}}},
		{"id":"accept_deal","text":"Aceitar para chegar ao mandante","effects":{"flags":["accepted_conspiracy_deal"],"relationships":{"n54":{"trust":1},"n25":{"hostility":1}}}},
		{"id":"record_deal","text":"Fingir aceitar e gravar a proposta","effects":{"flags":["recorded_conspiracy_deal"],"items":["gravacao_conselho"],"relationships":{"n54":{"hostility":2},"n55":{"respect":2}}}},
	]},
	"n59": {"prompt":"Miguel pergunta: “Agora que você sabe tudo... o que pretende fazer?”", "options":[
		{"id":"publish_truth","text":"Revelar toda a verdade e continuar jogando","effects":{"flags":["publish_truth"]}},
		{"id":"protect_people","text":"Revelar o esquema, preservando pessoas inocentes","effects":{"flags":["protect_innocents"]}},
		{"id":"take_control","text":"Usar a verdade para controlar o circuito","effects":{"flags":["seek_power"]}},
		{"id":"leave_the_circuit","text":"Revelar a verdade e abandonar esse mundo","effects":{"flags":["leave_pool"]}},
		{"id":"listen_before_deciding","text":"Ouvir Miguel e refazer a última tacada","effects":{"flags":["heard_miguel_without_absolution"]}},
	]},
}

static func mode_for(region_index: int, slot: int) -> StringName:
	var deterministic_roll := float(absi(hash("story-mode:%d:%d" % [region_index, slot])) % 10000) / 10000.0
	return random_story_mode(deterministic_roll)

static func random_story_mode(unit_roll: float = -1.0) -> StringName:
	var roll := randf() if unit_roll < 0.0 else clampf(unit_roll, 0.0, 0.999999)
	var total_weight := 0.0
	for mode_data in STORY_MODE_WEIGHTS:
		total_weight += float(mode_data.weight)
	var cursor := roll * total_weight
	for mode_data in STORY_MODE_WEIGHTS:
		cursor -= float(mode_data.weight)
		if cursor < 0.0:
			return StringName(mode_data.id)
	return StringName(STORY_MODE_WEIGHTS[-1].id)

static func mode_label(mode: StringName) -> String:
	match mode:
		&"nine_ball": return "Bola 9"
		&"ten_ball": return "Bola 10"
		&"mode_61": return "Modo 61"
		&"odd_even": return "Par ou Ímpar"
		_: return "Bola 8"

static func player_responses(index: int) -> Array:
	var source: Array = PLAYER_RESPONSES[clampi(index, 0, PLAYER_RESPONSES.size() - 1)]
	return [_miguelize(String(source[0])), _miguelize(String(source[1]))]

static func challenge(index: int) -> String:
	return CHALLENGE_PATTERNS[index % CHALLENGE_PATTERNS.size()]

static func loss(index: int, npc_name: String, region_name: String) -> String:
	return LOSS_PATTERNS[index % LOSS_PATTERNS.size()] % [npc_name, region_name]

static func profile(index: int) -> Dictionary:
	var safe_index := clampi(index, 0, 59)
	var content_index := safe_index - 30 if safe_index >= 30 else safe_index
	var district_index := floori(float(content_index) / 5.0)
	var contexts: Array[String] = ["DEPOIMENTO NA MESA", "PARTIDA CLANDESTINA", "DUELO PROFISSIONAL", "RECONSTRUÇÃO DO PASSADO", "PROVA SOB PRESSÃO", "CONFRONTO FINAL"]
	var objectives: Array[String] = [
		"Vença para conquistar confiança e abrir o próximo fragmento.",
		"Jogue a partida real sem deixar que a escolha feita fora da mesa seja apagada pelo placar.",
		"Enfrente a regra usada para medir, pressionar ou fabricar carreiras.",
		"Reconstrua na mesa uma versão da noite; a partida revela memória, não certeza absoluta.",
		"Vença para manter a prova fora do alcance do conselho.",
		"Cada vitória remove uma proteção entre você, a conspiração e Miguel.",
	]
	return {
		"role": NPC_ROLES[safe_index],
		"presentation": NPC_PRESENTATIONS[safe_index],
		"relations": NPC_RELATIONS[safe_index].duplicate(),
		"clue_id": "miguel_clue_%02d" % safe_index,
		"secret_level": 3 if safe_index in [4, 9, 19, 24, 29, 34, 44, 49, 54, 59] else (2 if safe_index % 5 == 0 else 1),
		"match_context": contexts[district_index],
		"match_objective": objectives[district_index],
	}

static func narrative_text(index: int, kind: String, fallback: String) -> String:
	var override: Dictionary = STORY_OVERRIDES.get(index, {})
	return _miguelize(String(override.get(kind, fallback)))

static func choice_for_npc(npc_id: String) -> Dictionary:
	return STORY_CHOICES.get(npc_id, {}).duplicate(true)

static func conversation_for(npc_data: Dictionary, story_state: Dictionary) -> Array:
	var result: Array = npc_data.get("conversation", []).duplicate(true)
	var npc_id := String(npc_data.get("id", ""))
	var consequence := _consequence_line(npc_id, story_state)
	if not consequence.is_empty() and result.size() >= 1:
		result.insert(maxi(result.size() - 1, 0), {"speaker":String(npc_data.get("name", "")), "text":consequence})
	return result

static func _consequence_line(npc_id: String, story_state: Dictionary) -> String:
	match npc_id:
		"n40":
			if STORY_STATE.has_flag(story_state, "trusted_press"):
				return "A imprensa chegou antes de você. Isso protegeu o arquivo e assustou duas fontes. Sua escolha ainda está se movendo."
			if STORY_STATE.has_flag(story_state, "held_professional_list"):
				return "Você não publicou a lista. Uma das pessoas nela aceitou falar porque percebeu que não seria usada como manchete."
		"n50":
			if STORY_STATE.has_flag(story_state, "protected_witnesses"):
				return "As testemunhas que você preservou entregaram uma página que nem Miguel sabia que existia."
			if STORY_STATE.has_flag(story_state, "exposed_miguel_early"):
				return "Sua revelação forçou o conselho a mover dinheiro. Perdemos uma fonte, mas agora podemos seguir a transferência."
		"n55":
			if STORY_STATE.has_flag(story_state, "recorded_conspiracy_deal"):
				return "A gravação da proposta abriu a arena. Eles achavam que estavam comprando seu silêncio."
			if STORY_STATE.has_flag(story_state, "accepted_conspiracy_deal"):
				return "A porta abriu, mas todos aqui sabem o preço que você prometeu pagar."
		"n59":
			if STORY_STATE.has_flag(story_state, "faced_miguel_honestly"):
				return "Miguel não pede que você o perdoe. Pela primeira vez, ele conta também as partes que o envergonham."
	return ""

static func _miguelize(text: String) -> String:
	return text
