class_name StoryContent
extends RefCounted

# Cada distrito alterna as três regras sem repetir o mesmo modo em sequência.
const MODE_PATTERNS: Array[Array] = [
	[&"eight_ball", &"nine_ball", &"mode_61", &"eight_ball", &"nine_ball", &"mode_61", &"nine_ball", &"eight_ball", &"mode_61", &"eight_ball"],
	[&"nine_ball", &"mode_61", &"eight_ball", &"nine_ball", &"mode_61", &"eight_ball", &"mode_61", &"nine_ball", &"eight_ball", &"mode_61"],
	[&"mode_61", &"eight_ball", &"nine_ball", &"mode_61", &"eight_ball", &"nine_ball", &"eight_ball", &"mode_61", &"nine_ball", &"eight_ball"],
	[&"eight_ball", &"mode_61", &"nine_ball", &"eight_ball", &"mode_61", &"nine_ball", &"mode_61", &"eight_ball", &"nine_ball", &"mode_61"],
	[&"nine_ball", &"eight_ball", &"mode_61", &"nine_ball", &"eight_ball", &"mode_61", &"eight_ball", &"nine_ball", &"mode_61", &"nine_ball"],
	[&"mode_61", &"nine_ball", &"eight_ball", &"mode_61", &"nine_ball", &"eight_ball", &"nine_ball", &"mode_61", &"eight_ball", &"mode_61"],
]

# Conteúdo dos rivais 6–10 de cada distrito. São cenas autorais, não adaptações.
const EXTRA_INTROS: Array[String] = [
	"Esse giz pertenceu a Noa Valente. Se reconheceu as iniciais, você não chegou por acaso.",
	"A quebra daquela final foi ensaiada durante semanas. A ordem das bolas entrega quem estava na sala.",
	"Encontrei uma fotografia sob o trilho esquerdo. Alguém tentou escondê-la sem desmontar a mesa.",
	"Três tabelas formam uma rota até a porta que não aparece na planta do bar.",
	"Antes das luzes morrerem, a jukebox repetiu quatro notas. Eu ainda escuto quando a casa fica vazia.",
	"O gerador deixou uma assinatura elétrica impossível de produzir por acidente.",
	"O terminal dois guardou as posições da branca depois que o placar foi declarado encerrado.",
	"O elevador desceu vazio às 02:17, mas voltou carregando uma credencial ativa.",
	"Alguém apagou uma coluna inteira das estatísticas. Eu reconstruí cada número.",
	"O camarote foi aberto por uma linha de código assinada por quem jurou nunca ter entrado aqui.",
	"Uma imagem sobreviveu dentro da jukebox. Nela, Noa não foge: protege alguém.",
	"A fita sem rótulo contém uma combinação de bolas que funciona como chave.",
	"A ordem para cortar a transmissão veio de uma voz treinada para soar calma.",
	"Quatro batidas atravessam a música e abrem um arquivo que nenhum patrocinador deveria ver.",
	"Cinco tacos deixaram o depósito antes da final; apenas quatro voltaram.",
	"As luzes do terraço desenharam coordenadas na névoa. Noa queria que alguém olhasse para cima.",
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
	"O taco da final conserva uma impressão microscópica. A mão que o segurou não era de Noa.",
	"Você trouxe cada testemunho até a minha mesa. Agora descobrirá por que eu precisava que a cidade acreditasse numa mentira.",
]

const EXTRA_STORY_BEATS: Array[String] = [
	"Amara restaurou o giz e encontrou sob a camada azul a marca pessoal de Noa. O objeto foi deixado como pedido de ajuda, não como confissão.",
	"João refez a abertura registrada. A formação só poderia ter sido montada antes da entrada do público, por alguém da organização.",
	"Kiara ampliou a foto: Noa conduz uma jovem testemunha para fora do salão enquanto seguranças fecham as saídas laterais.",
	"Tomás seguiu as três reflexões e encontrou a antiga passagem de serviço que liga o Veludo ao metrô do Cobalto.",
	"Mei reconheceu nas quatro notas o código usado pelos técnicos da liga. A mensagem completa diz: 'terminal dois, treze segundos'.",
	"Idris provou que o corte foi comandado localmente. A energia do bairro nunca caiu; apenas os prédios ligados à liga ficaram escuros.",
	"Yuna recuperou o mapa da mesa. Depois do anúncio do campeão, alguém recolocou a nove e repetiu a tacada para as câmeras.",
	"Leandro cruzou o elevador com a credencial de Viktor. O cartão foi clonado, mas o original estava no Terraço Aurora.",
	"Nadia refez a coluna: nove partidas anteriores foram usadas para prever quem aceitaria dinheiro e quem precisaria ser ameaçado.",
	"Ezra isolou a assinatura ECLIPSE-6. O código não pertence a uma pessoa; pertence ao conselho que controlava a arena.",
	"Alba revelou que Noa retirou uma criança do corredor segundos antes do tumulto. A versão oficial transformou resgate em fuga.",
	"Felix executou a combinação e abriu um áudio bruto. Nele, Viktor implora por mais uma noite antes da demolição.",
	"Simone identificou a voz do advogado do Meridian. Ele ordena que o vídeo seja cortado antes de mencionar uma empresa chamada Eclipse Norte.",
	"Jamal separou as batidas da bateria e encontrou a chave do arquivo financeiro. O pagamento antecede o apagão em seis meses.",
	"Petra rastreou o quinto taco até o Terraço Aurora. Era de Noa e foi usado para gravar uma mensagem na própria sola.",
	"Noor projetou as coordenadas sobre a cidade. Elas marcam clubes endividados que a Eclipse Norte tentou comprar depois do escândalo.",
	"Lucas demonstrou que Viktor não poderia alcançar o gerador no horário registrado. Alguém fabricou o trajeto para incriminá-lo também.",
	"Akiko reconheceu o efeito: Noa ensinou a técnica a Magnus Crown quando ambos ainda eram parceiros de treino.",
	"Samir leu as iniciais e encontrou o nome de cinco testemunhas escondidas. Todas perderam trabalho ou patrocínio depois da final.",
	"Freya comparou a sola às botas da equipe de Magnus. A marca prova acesso, mas ainda não prova quem deu a ordem.",
	"Valentina mostrou que a aposta tardia não buscava dinheiro. Ela transferia o direito de compra da arena se o circuito fosse suspenso.",
	"André gravou o depoimento do crupiê: Magnus prometeu salvar os clubes, mas exigiu silêncio sobre a empresa de fachada.",
	"Carmen observou o mesmo gesto em vídeos do conselho. Magnus alinhava seis moedas antes de cada votação sobre as dívidas.",
	"Diego abriu o cofre e encontrou cartas de despejo já assinadas. O apagão era a etapa final de um plano imobiliário.",
	"Sora recompôs os pagamentos. Viktor aceitou encobrir a fraude para impedir uma demolição imediata; Magnus usou a concessão para tomar o circuito inteiro.",
	"Nia ligou os vetores das câmeras e encontrou o ponto onde Noa gravou uma cópia independente da final.",
	"Pavel desmontou o álibi climático e localizou o veículo de Magnus chegando onze minutos antes do corte.",
	"Amina abriu os registros da Eclipse Norte. Os beneficiários finais são Magnus e dois conselheiros já afastados pelas próprias testemunhas.",
	"Ren comparou a impressão do taco com fotos públicas. Magnus executou a tacada forjada enquanto o salão estava vazio.",
	"Magnus admite ter planejado o apagão, alterado o placar e culpado Noa. Diz que destruir reputações foi o preço para manter a arena sob seu controle.",
]

const EXTRA_REVEALS: Array[String] = [
	"O giz não acusa Noa; aponta para João e para a formação original da abertura.",
	"A ordem das bolas prova preparação interna. Kiara tem a imagem de quem tentou impedir o plano.",
	"Noa saiu protegendo uma testemunha. Tomás conhece a passagem usada naquela fuga.",
	"A passagem termina no Cobalto. Mei sabe decifrar a mensagem deixada para os técnicos.",
	"A mensagem é clara: terminal dois, treze segundos. Maya abrirá o subsolo quando o distrito estiver vencido.",
	"O bairro nunca perdeu energia. Yuna preservou a mesa digital manipulada depois do encerramento.",
	"A repetição da tacada fabricou o vídeo oficial. Leandro rastreou a credencial usada no elevador.",
	"O cartão de Viktor foi clonado. Nadia sabe por que certos jogadores foram escolhidos como alvos.",
	"A planilha era um mapa de vulnerabilidades. Ezra encontrou o grupo que a encomendou.",
	"ECLIPSE-6 liga o conselho à Galeria Retrô. Otávio ainda guarda a gravação que eles não conseguiram cortar.",
	"A imagem absolve a fuga de Noa. Felix consegue abrir o áudio escondido na fita.",
	"Viktor temia a demolição, mas outra voz comandava. Simone reconheceu quem falava pelo Meridian.",
	"A voz menciona Eclipse Norte. Jamal possui a chave sonora do primeiro pagamento.",
	"O dinheiro começou muito antes da final. Petra sabe onde foi parar o taco de Noa.",
	"A mensagem na sola aponta para o Terraço Aurora. Imani espera a história inteira, não apenas suspeitas.",
	"Os clubes eram o alvo. Lucas pode quebrar o álibi que protege o verdadeiro operador.",
	"Viktor também foi enquadrado. Akiko identificou quem aprendeu o efeito deixado na branca.",
	"Magnus conhecia a técnica. Samir preservou os nomes de quem ele pressionou.",
	"As cinco testemunhas ligam o plano ao Meridian. Freya tem a prova física do acesso à arena.",
	"A sola pertence à equipe de Magnus. Elena pode abrir o caminho financeiro sem colocar os antigos funcionários em risco.",
	"A ficha transferia a arena. André guardou a voz de quem recusou participar.",
	"O depoimento descreve Magnus e sua promessa. Carmen reconhece o gesto que confirma a identidade.",
	"As seis moedas eram sua assinatura. Diego possui a planta do cofre onde o plano completo foi escondido.",
	"As cartas mostram que a cidade seria despejada clube por clube. Sora consegue seguir cada pagamento.",
	"Viktor cedeu; Magnus tomou o controle. A Arena Eclipse é o único lugar onde o registro pode ser transmitido inteiro.",
	"A cópia de Noa está no ponto cego. Pavel sabe desmontar o último álibi público de Magnus.",
	"O veículo estava na arena. Amina pode ligar a chegada à empresa que recebeu os imóveis.",
	"A Eclipse Norte termina em Magnus. Ren possui a impressão que o coloca diante da mesa adulterada.",
	"A mão é de Magnus Crown. Ele aguarda a última partida porque acredita que ninguém vencerá carregando toda a verdade.",
	"A transmissão está aberta. A cidade viu sua confissão, Noa saiu do esconderijo e o circuito pode voltar sem dono oculto.",
]

# Duas respostas exclusivas do jogador para cada um dos 60 encontros.
const PLAYER_RESPONSES: Array[Array] = [
	["Noa me ensinou que a mesa registra aquilo que as pessoas tentam esquecer.", "Não quero um culpado fácil; quero a primeira verdade que resista à luz."],
	["Eu vi o medo quando mencionei o apagão. Você viu mais do que contou a Dante.", "Mostre o caminho do carro e eu assumo o risco de segui-lo."],
	["Uma tacada depois do encerramento não é treino; é fabricação de resultado.", "Dê-me o horário completo e eu descubro quem ainda jogava no escuro."],
	["Símbolos não confessam, mas mãos deixam hábitos.", "Se a marca voltou a aparecer, ela pode ligar esta mesa ao próximo distrito."],
	["Não atravessei o bairro para colecionar rumores.", "Vou vencer os dez. Depois, essa chave não ficará escondida outra vez."],
	["Reconheço as iniciais. Reconhecer não significa aceitar a versão oficial.", "Limpe o giz; quero saber o que Noa tentou dizer sem usar palavras."],
	["A posição inicial é uma testemunha que ninguém consegue intimidar.", "Monte a quebra verdadeira e veremos quem precisava chegar antes do público."],
	["Se esconderam a foto na mesa, esperavam que apenas um jogador a encontrasse.", "Amplie cada sombra. Noa pode ter saído por um motivo diferente do que disseram."],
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
	["Se Noa salvou alguém, a história oficial foi construída para inverter coragem e culpa.", "Mostre a imagem completa. Quero devolver o gesto a quem o realizou."],
	["Viktor implora por uma noite, não por uma vitória.", "Abra o áudio bruto. A diferença entre desespero e conspiração importa."],
	["Uma voz calma pode ordenar coisas cruéis sem elevar o tom.", "Identifique o sotaque, mas não condene uma cidade inteira por ele."],
	["O ritmo escondeu dinheiro onde investigadores procuravam palavras.", "Use as quatro batidas. Quero ver quando o plano começou de verdade."],
	["Um taco ausente liga jogador, oficina e destino.", "Siga a peça, Petra. Objetos viajam por rotas que mentiras não conseguem controlar."],
	["Noa treinava posição para proteger o futuro, não para desaparecer dele.", "Se deixou um mapa, esperava que alguém terminasse o percurso."],
	["O gerador aceso transforma o apagão num palco.", "Diga quem tinha a chave e eu perguntarei quem escreveu o roteiro."],
	["Nomes escondidos em ângulos ainda pertencem a pessoas reais.", "Decodifique o primeiro. Eu não exponho os demais antes de poder protegê-los."],
	["A postura canhota estreita a lista, mas não substitui prova.", "Compare treino e filmagem. Quero certeza antes de pronunciar o nome."],
	["Uma reunião secreta pode ser armadilha ou pedido de socorro.", "Entregue o bilhete. Elena terá a chance de explicar antes do confronto."],
	["Comprar clubes depois de destruí-los é o motivo que faltava.", "Projete as coordenadas. Quero ver o tamanho real do que estava em jogo."],
	["Metros e segundos não aceitam suborno.", "Refaça o trajeto. Se Viktor foi enquadrado, a culpa muda de lugar."],
	["Reconheço a técnica de Noa, mas também lembro a quem ela foi ensinada.", "Mostre a marca completa. Um aluno pode ter usado a lição contra o mestre."],
	["Cinco testemunhas não são peças; são pessoas que viveram com a ameaça.", "Dê-me apenas o necessário para protegê-las e avançar."],
	["A sola coloca uma equipe no painel, não uma ordem na boca de alguém.", "Leve a prova ao Meridian. O dinheiro pode completar o que o couro começou."],
	["O Meridian financiava sonhos antes de financiar silêncio.", "Quero saber quando proteção virou controle e quem atravessou essa linha."],
	["Admitir participação não apaga o dano, mas impede que a mentira continue inteira.", "Conte a aposta sem se poupar. Jade decidirá se sua página confirma o resto."],
	["Roubar a prova foi crime ou foi a única forma de impedir outro crime.", "Abra a página. Depois julgamos o método com todos os fatos sobre a mesa."],
	["Pagar a dívida da arena explica o medo, não justifica destruir Noa.", "Mostre os valores. Quero descobrir quem transformou resgate em domínio."],
	["Uma mão guiada ainda escolhe não largar a caneta.", "Diga de quem era. Viktor também terá de responder pelo que aceitou."],
	["A ficha não vale dinheiro; vale a posse de tudo que cercava a mesa.", "Mostre a data. Se emitiram depois do fechamento, alguém já celebrava o golpe."],
	["Recusar o envelope custou um emprego e preservou uma testemunha.", "Eu ouvirei o depoimento sem pedir que ele reviva mais do que o necessário."],
	["Gestos repetidos traem quem acredita controlar a própria imagem.", "Mostre as gravações. Quero reconhecer Magnus antes que outra pessoa seja culpada."],
	["Um cofre com planta escondida foi preparado para ser aberto no momento certo.", "Abra-o, Diego. Talvez Noa tenha planejado nossa chegada durante todos estes anos."],
	["Comprar ruas inteiras explica por que tantos foram silenciados ao mesmo tempo.", "Siga a sequência até a Arena Eclipse. A cidade merece saber o preço de sua noite."],
	["Salvar paredes não autorizava Viktor a sacrificar nomes.", "Ele terá a oportunidade de confessar diante da mesma mesa que tentou preservar."],
	["Congelar a conta manteve a prova viva, mas também manteve você em perigo.", "Entregue apenas o código. Eu carrego o restante até o fim."],
	["Uma porta aberta por medo ainda permitiu que o plano acontecesse.", "Não preciso que se perdoe agora. Preciso que diga quem passou por ela."],
	["Reunir a cidade é mais difícil do que vencer uma final.", "Se eles confiaram em você, vou jogar para merecer essa confiança também."],
	["Noa estar vivo muda minha esperança, não muda a responsabilidade de vocês.", "Mostre onde guardou a cópia. A verdade só vale se puder ser ouvida."],
	["O ponto cego era o único lugar onde a câmera podia testemunhar sem ser vista.", "Recupere a gravação. Cada vetor finalmente terá voz."],
	["Uma tempestade inventada é um álibi frágil para quem esqueceu de olhar o céu.", "Traga o registro e o horário do veículo. Magnus ficará sem distância para esconder-se."],
	["Empresa sem pessoas é apenas uma máscara com conta bancária.", "Retire a última camada. Quero os beneficiários, não outro nome de fachada."],
	["A impressão não conta intenção, mas coloca a mão certa no taco certo.", "Compare sem pressa. Esta é a prova que não podemos errar."],
	["Você confundiu preservar a arena com possuir todos que a amavam.", "Esta partida não decide se a verdade existe. Decide se você conseguirá impedi-la de sair."],
]

const CHALLENGE_PATTERNS: Array[String] = [
	"Começaremos por %s. Meu estilo é %s; aqui, intenção aparece antes do impacto.",
	"A pista muda de mãos numa partida de %s. Contra uma pessoa %s, pressa vira confissão.",
	"A mesa escolheu %s para este capítulo. Vença minha leitura %s e leve o que preservei.",
	"Nada de discurso depois do giz: %s. Minha abordagem %s separa curiosidade de compromisso.",
	"A verdade seguinte custa uma vitória em %s. Prepare-se para meu jogo %s.",
	"Vamos medir sua versão em %s. Eu jogo como alguém %s e não entrego prova a quem improvisa coragem.",
	"O próximo fragmento será decidido em %s. Meu método %s cobra cada erro de julgamento.",
	"Nesta casa, depoimento vem depois de %s. Enfrente meu estilo %s sem pedir caminho fácil.",
	"A regra desta noite é %s. Minha técnica %s mostrará se você sabe sustentar o que descobriu.",
	"Fechamos este trecho com %s. Supere meu jogo %s e a próxima porta deixa de ser segredo.",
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

static func mode_for(region_index: int, slot: int) -> StringName:
	return StringName(MODE_PATTERNS[clampi(region_index, 0, MODE_PATTERNS.size() - 1)][clampi(slot, 0, 9)])

static func mode_label(mode: StringName) -> String:
	match mode:
		&"nine_ball": return "Bola 9"
		&"mode_61": return "Modo 61"
		_: return "Bola 8"

static func player_responses(index: int) -> Array:
	return PLAYER_RESPONSES[clampi(index, 0, PLAYER_RESPONSES.size() - 1)]

static func challenge(index: int, personality: String, mode: StringName) -> String:
	return CHALLENGE_PATTERNS[index % CHALLENGE_PATTERNS.size()] % [mode_label(mode), personality]

static func loss(index: int, npc_name: String, region_name: String) -> String:
	return LOSS_PATTERNS[index % LOSS_PATTERNS.size()] % [npc_name, region_name]
