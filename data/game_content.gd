class_name GameContent
extends RefCounted

const REGIONS: Array[Dictionary] = [
	{"id":"velvet","name":"Bairro Veludo","room":"Bar da Esquina","difficulty":&"beginner","difficulty_label":"ATO I • MISTÉRIO","unlock_wins":0,"entry":0,"reward":100,"completion_bonus":300,"felt":"#1689ae","rail":"#731d22","accent":"#75d7ed","portrait":0,"npc_name":"Dante Rocha","story_title":"RUMORES SOB O FELTRO","story":"Você cresceu ouvindo que Miguel Valença, seu pai, manipulou a última grande final e abandonou a família. No Veludo, dez pessoas repetem essa história com pequenas diferenças — até uma carta e apostas anormais tornarem a versão oficial impossível de ignorar.","npc_ids":["n00","n01","n02","n03","n04","n30","n31","n32","n33","n34"]},
	{"id":"cobalt","name":"Distrito Cobalto","room":"Clube Subsolo","difficulty":&"normal","difficulty_label":"ATO II • SUBMUNDO","unlock_wins":10,"entry":0,"reward":130,"completion_bonus":450,"felt":"#14578a","rail":"#202b48","accent":"#39d5f2","portrait":5,"npc_name":"Maya Kwon","story_title":"AS APOSTAS","story":"As cifras contra Miguel levam ao circuito clandestino. Dívidas, convites e partidas combinadas ligam jogadores pressionados a pessoas que tratam clubes e carreiras como garantias. Entrar, recusar, infiltrar ou denunciar terá consequências tardias.","npc_ids":["n05","n06","n07","n08","n09","n35","n36","n37","n38","n39"]},
	{"id":"retro","name":"Galeria Retrô","room":"Salão Fita Dourada","difficulty":&"normal","difficulty_label":"ATO III • PODER","unlock_wins":20,"entry":0,"reward":170,"completion_bonus":650,"felt":"#8a365e","rail":"#563621","accent":"#ffbd58","portrait":10,"npc_name":"Otávio Reis","story_title":"JOGADORES À VENDA","story":"No circuito profissional, a queda de Miguel deixa de parecer um caso isolado. Resultados suspeitos, patrocínios retirados e carreiras fabricadas apontam para uma coordenação maior — mas vítimas e cúmplices ainda ocupam as mesmas mesas.","npc_ids":["n10","n11","n12","n13","n14","n40","n41","n42","n43","n44"]},
	{"id":"aurora","name":"Terraço Aurora","room":"Sky Lounge","difficulty":&"hard","difficulty_label":"ATO IV • MEMÓRIA","unlock_wins":30,"entry":0,"reward":220,"completion_bonus":900,"felt":"#59358c","rail":"#37204d","accent":"#f0bc4f","portrait":15,"npc_name":"Ícaro Vale","story_title":"MEMÓRIAS EM CONFLITO","story":"Testemunhas da noite decisiva oferecem versões incompatíveis. Fotografias, objetos, áudios e reconstruções de mesa revelam que lembrar também é escolher — e que Miguel protegeu pessoas enquanto escondia a verdade da própria família.","npc_ids":["n15","n16","n17","n18","n19","n45","n46","n47","n48","n49"]},
	{"id":"casino","name":"Cassino Meridian","room":"Sala Ouro Negro","difficulty":&"hard","difficulty_label":"ATO V • CONSPIRAÇÃO","unlock_wins":40,"entry":0,"reward":280,"completion_bonus":1250,"felt":"#176044","rail":"#241b18","accent":"#e9c252","portrait":20,"npc_name":"Elena Dourado","story_title":"O PREÇO DA VERDADE","story":"O livro-caixa conecta apostas, patrocinadores, empresários e clubes tomados depois do escândalo. Miguel sabia demais, mas também mentiu, reteve provas e aceitou dinheiro sujo para retirar testemunhas. Inocência já não é uma resposta suficiente.","npc_ids":["n20","n21","n22","n23","n24","n50","n51","n52","n53","n54"]},
	{"id":"eclipse","name":"Circuito Eclipse","room":"Arena dos Mestres","difficulty":&"professional","difficulty_label":"ATO VI • CONFRONTO","unlock_wins":50,"entry":0,"reward":360,"completion_bonus":1800,"felt":"#185b54","rail":"#121725","accent":"#42e6e2","portrait":25,"npc_name":"Viktor Soren","story_title":"A ÚLTIMA TACADA","story":"Com as provas reunidas, você retorna à arena onde Miguel foi destruído. Cada vitória desmonta uma proteção da conspiração. No fim, seu pai está vivo — e descobrir o que aconteceu importa menos do que decidir o que fazer com a verdade.","npc_ids":["n25","n26","n27","n28","n29","n55","n56","n57","n58","n59"]}
]

const NPC_NAMES: Array[String] = [
	"Dante Rocha","Lia Moreno","Caio Venturi","Nina Luz","Beto Cruz",
	"Maya Kwon","Ravi Santos","Zoe Calder","Malik Stone","Vera Byte",
	"Otávio Reis","Celeste Prado","Hugo Flash","Lola Vinyl","Nico Bronze",
	"Ícaro Vale","Thea Sky","Kenji Sol","Ayla Moon","Sandro Vega",
	"Elena Dourado","Bruno Royale","Jade Fortune","Marco Silver","Selene Lux",
	"Viktor Soren","Hana Frost","Darius Black","Ítalo Nova","Cássia Wolf"
]

const NPC_PERSONALITIES: Array[String] = [
	"mentor paciente","competidora direta","inventor de tabelas","artista intuitiva","veterano brincalhão",
	"estrategista precisa","atacante veloz","analista silenciosa","defensor calculista","especialista em efeito",
	"guardião da tradição","colecionadora elegante","showman imprevisível","caçadora de combos","técnico metódico",
	"campeão de posição","especialista aérea","leitor de ângulos","minimalista disciplinada","jogador de risco",
	"anfitriã imperturbável","apostador cerebral","oportunista audaciosa","banqueiro defensivo","mestra psicológica",
	"lenda rigorosa","precisão glacial","potência controlada","criativo impossível","campeã completa"
]

const NPC_INTROS: Array[String] = [
	"O circuito começa nesta mesa. Mostre que sabe ouvir o tecido.","Dante falou de você. Eu prefiro ver a acreditar.","Uma tabela bem usada vale mais que força.","Cada bola deixa um rastro de luz. Siga o seu.","Última parada do bairro. Depois daqui, a cidade fica séria.",
	"Seu histórico chegou antes de você. Vamos conferir os dados.","Pense rápido; eu não deixo a mesa esfriar.","Encontrei um padrão nas partidas do apagão.","Nem toda vitória exige encaçapar. Aprenda a esconder.","A sequência aponta para a Galeria Retrô. Vença e eu libero o arquivo.",
	"Esta mesa viu a última final honesta.","A fita foi dividida por segurança. Minha parte tem um preço: habilidade.","Faça uma tacada que mereça replay.","Três bolas seguidas e talvez eu conte o que ouvi naquela noite.","Junte os trechos. O nome está quase aparecendo.",
	"Controle a branca e eu abro as portas do terraço.","Aqui o vento muda a coragem, não a física.","O sabotador não jogava; ele comprava jogadores.","Sem excesso. A tacada perfeita desperdiça nada.","Ícaro guarda o último nome. Primeiro sobreviva ao meu risco.",
	"Bem-vindo ao lugar onde moedas escondem segredos.","Eu vi a aposta que encerrou a liga.","O livro-caixa está no cofre, mas a combinação são vitórias.","Protejo posições como protejo contas.","Viktor recebeu o pagamento. Descubra por quê.",
	"Chegou até mim. Agora jogue sem a ajuda da fama.","Precisão não é frieza; é respeito pela mesa.","Vou testar se seu taco aguenta pressão.","O circuito precisa de imaginação, não de outro imitador.","Meu nome ficou no troféu de uma final que nunca venci. Enfrente-me antes de procurar quem escreveu aquela mentira."
]

const NPC_STORY_BEATS: Array[String] = [
	"Eu aprendi com a dona deste bar quando a liga ainda cabia numa única rua. O apagão levou o troféu, mas não levou nossa memória.",
	"Na noite do blecaute eu vi um carro oficial sair sem acender os faróis. Desde então, procuro alguém corajoso para seguir essa pista.",
	"Consertei o marcador queimado e encontrei uma jogada gravada depois do horário da final. Alguém continuou jogando no escuro.",
	"As marcas no tecido formam o símbolo da antiga liga. Quem apagou as luzes deixou uma assinatura sem perceber.",
	"Guardei a chave do Clube Cobalto por anos. Só entrego a quem derrotar os cinco estilos que protegeram este bairro.",
	"Os servidores registraram uma alteração no placar treze segundos antes do apagão. Não foi acidente; foi sincronizado.",
	"Eu entregava tacos aos finalistas. Um deles pediu peso extra na madrugada, mas nunca chegou a usar o equipamento.",
	"Cruzei horários e descobri que as câmeras foram desligadas de dentro do clube. O invasor conhecia cada corredor.",
	"Minha defesa atrasou a partida naquela noite. Foi o tempo suficiente para eu ouvir alguém negociando no camarote.",
	"Recuperei um arquivo chamado Fita Dourada. A senha está dividida entre os campeões da Galeria Retrô.",
	"Fui árbitro da última final honesta. A gravação prova que o resultado oficial foi trocado após o público sair.",
	"Meu fragmento mostra uma mulher com um anel de meridiano entregando um envelope ao organizador.",
	"O replay revela uma bola recolocada entre cortes. Alguém fabricou a tacada que decidiu o campeonato.",
	"Eu tocava no salão naquela noite. Atrás da música, gravei a voz de quem comprou o silêncio dos jogadores.",
	"Restaurei os trechos e encontrei coordenadas do Terraço Aurora escondidas no áudio. A próxima resposta está acima da cidade.",
	"Treinei o campeão que desapareceu. Ele não fugiu: subiu ao terraço para proteger a lista de envolvidos.",
	"Do alto vi o gerador secundário funcionando durante todo o apagão. Apenas a arena principal foi desligada.",
	"Meu mapa de ângulos esconde nomes nas linhas. O primeiro é de um diretor do Cassino Meridian.",
	"O sabotador errou ao alinhar a branca. Pela posição, sei que ele era canhoto e treinava neste terraço.",
	"Arrisquei tudo para recuperar o último bilhete. Nele, Ícaro marcou uma reunião secreta no salão Ouro Negro.",
	"Minha família fundou o Meridian para financiar jogadores, não para comprar finais. Quero limpar esse nome.",
	"Aceitei a aposta que financiou o apagão sem conhecer o plano completo. Esta partida é a minha chance de reparar isso.",
	"Roubei uma página do livro-caixa antes que fosse queimado. Ela aponta pagamentos para a Arena Eclipse.",
	"Os valores não compraram jogadores; pagaram as dívidas da arena. Alguém sacrificou a liga para salvar o prédio.",
	"Viktor assinou o recibo final, mas Selene viu outra mão guiando a caneta. Vença e direi de quem era.",
	"Eu assinei porque a arena seria demolida. Minha escolha salvou a mesa e destruiu a confiança de todos.",
	"Mantive congelada a conta que recebeu o dinheiro. O verdadeiro comprador ainda acredita que venceu.",
	"Fui segurança da final e deixei o responsável entrar. Carrego essa falha em cada tacada desde então.",
	"Reuni jogadores de todas as regiões para reabrir o circuito sem patrocinador. Falta alguém capaz de liderá-los.",
	"Fui anunciado campeão numa final que não terminou. Miguel me tirou da arena e permaneceu escondido para proteger as testemunhas; carrego o troféu falso como prova do que aceitamos."
]

const NPC_REVEALS: Array[String] = [
	"Você respeitou a mesa. Procure Lia; ela viu o primeiro movimento naquela noite.", "O carro seguia para o Cobalto. Caio guardou a chave que abre o subsolo.",
	"O marcador gravou 02:17. Nina reconhece esse horário no símbolo deixado no tecido.", "A assinatura é um eclipse cortado ao meio. Beto sabe onde o desenho reapareceu.",
	"A chave é sua. No Cobalto, Maya consegue ler o que o apagão tentou esconder.", "Os treze segundos apontam para Ravi, o último técnico autorizado no sistema.",
	"O taco modificado pertencia a um reserva. Zoe encontrou o nome apagado da ficha.", "O acesso interno veio do camarote. Malik ouviu a conversa atrás da porta.",
	"A voz dizia 'protejam a arena'. Vera recuperou o arquivo que completa a frase.", "A senha abre a Fita Dourada. Otávio espera você na Galeria Retrô.",
	"O placar foi alterado às 02:17. Celeste possui o enquadramento que faltava.", "O anel traz o selo Meridian. Hugo consegue ampliar o reflexo no vídeo.",
	"A bola foi recolocada por alguém fora de quadro. Lola gravou os passos dessa pessoa.", "A voz pertence ao organizador, mas ele recebia ordens. Nico localizou as coordenadas.",
	"As coordenadas levam ao Terraço Aurora. Ícaro conhece o campeão desaparecido.", "O campeão deixou um mapa com Thea antes de sumir.",
	"O gerador nunca falhou. Kenji descobriu quem tinha a única chave do painel.", "O nome codificado é Meridian. Ayla consegue identificar o jogador canhoto.",
	"A postura pertence a um funcionário da arena, não a um competidor. Sandro recuperou seu bilhete.", "O encontro foi marcado por Elena Dourado. Ela quer contar a versão do cassino.",
	"O Meridian tentou salvar a arena, mas Bruno aceitou a aposta que tornou tudo possível.", "Eu errei. Jade impediu que destruíssem a única prova restante.",
	"A página cita Viktor Soren. Marco pode explicar por que os pagamentos eram tão altos.", "O dinheiro quitou a demolição. Selene viu quem transformou o resgate em sabotagem.",
	"A mão era de Mara Crown. Antes dela, Viktor precisa admitir sua participação.", "Eu salvei paredes e perdi pessoas. Hana preservou a conta que revela o comprador.",
	"A conta pertence a uma empresa de fachada. Darius reconhece quem a escoltava.", "Eu deixei Mara entrar. Ítalo reuniu todos que querem reconstruir o circuito.",
	"As seis regiões escolheram você. Só Mara pode encerrar a história na mesa.", "Miguel está vivo e deixou a cópia da final no ponto cego da arena. Nia Vector sabe reconstruir o caminho das câmeras."
]

const PLAYER_REPLIES: Array[Array] = [
	["Não vim buscar fama. Quero descobrir por que a liga desapareceu.", "Se a verdade ficou nesta mesa, vou encontrá-la bola por bola."],
	["Treze segundos bastam para mudar um placar, não para apagar todas as testemunhas.", "Abra o arquivo. Eu assumo o risco do que estiver nele."],
	["Uma gravação cortada ainda deixa marcas. Vamos reconstruir a noite inteira.", "Entregue seu fragmento quando a última bola cair."],
	["Do alto, todo segredo parece pequeno. De perto, ainda pesa sobre quem o guarda.", "Não preciso do nome fácil; preciso da prova certa."],
	["Dinheiro compra silêncio, mas não muda a trajetória de uma bola.", "Abra o livro-caixa. Depois desta partida, ninguém poderá escondê-lo."],
	["Eu atravessei as seis regiões ouvindo versões diferentes da mesma noite.", "Chega de atalhos. Vamos decidir o futuro do circuito na mesa."],
]

const CUE_NAMES: Array[String] = [
	"Aurora","Pulso Cobalto","Veludo Real","Zênite","Eclipse Prime",
	"Brasa Urbana","Marfim Noturno","Cometa Azul","Ritmo Bronze","Íris Neon",
	"Fita Dourada","Cobre Lunar","Prisma Violeta","Nômade","Órbita",
	"Safira 9","Mogno Clássico","Cromo Zero","Tempestade","Sereno",
	"Meridian","Fortuna Negra","Dama de Ouro","Royal Flush","Diamante Frio",
	"Fóton","Pulso Solar","Horizonte","Quasar","Singularidade",
	"Lenda Veludo","Mestre Cobalto","Coroa Aurora","Imperador Eclipse","Midnight Runout"
]

const CUE_MOTIFS: Array[String] = [
	"maple mel com butt em nogueira e anéis turquesa", "fibra azul-cobalto com recortes de prata", "jacarandá vinho com filetes marfim", "carbono violeta e encaixe flutuante", "obsidiana fosca com coroa de titânio",
	"freijó tostado com pulso vermelho", "maple claro e madrepérola leitosa", "carbono azul com ponta aerodinâmica", "cobre escovado e couro tabaco", "laca púrpura com inlays iridescentes",
	"madeira âmbar inspirada nos salões dos anos 70", "nogueira lunar com aros champanhe", "carbono prismático com detalhes ametista", "ébano de viagem com geometria minimalista", "liga grafite com órbitas gravadas",
	"safira esmaltada e maple selecionado", "mogno clássico com diamantes discretos", "cromo acetinado e grip técnico", "carbono negro com veios elétricos", "maple cinza de acabamento ultrassuave",
	"ébano Meridian com ouro fosco", "carbono preto e padrões de roleta", "laca marfim com joalheria dourada", "nogueira cassino com inlay geométrico", "titânio frio com fragmentos cristalinos",
	"fibra fotônica com linha ciano", "madeira solar com cobre luminoso", "carbono horizonte em degradê azul", "obsidiana cósmica e madrepérola", "núcleo negro com anéis concêntricos",
	"jacarandá de campeonato e ouro envelhecido", "carbono de precisão com assinatura cobalto", "ébano real com coroa violeta", "titânio eclipse com filigrana escura", "edição máxima em obsidiana, ouro e luz neon"
]

const CUE_NAMES_EXTRA: Array[String] = [
	"Atlas Carbon", "Vanta Pro", "Monaco Pearl", "Crimson Falcon", "Arctic Edge",
	"Titan Pulse", "Emerald Viper", "Sakura Steel", "Obsidian Wave", "Azure Knight",
	"Solaris X", "Phantom Rose", "Nordic Ash", "Cobra Imperial", "Ocean Drive",
	"Volt Matrix", "Aurum Heritage", "Dragon Glass", "Midnight Ivory", "Velocity Red",
	"Celestial Teal", "Granite One", "Phoenix Gold", "Royal Carbon", "Nebula Chrome",
	"Samurai Black", "Artemis Pearl", "Magma Core", "Infinity Blue", "World Champion"
]

const CUE_MOTIFS_EXTRA: Array[String] = [
	"carbono aeronáutico e anéis de platina", "ébano fosco com grip técnico segmentado", "maple europeu com madrepérola azul", "jacarandá carmesim e liga de titânio", "freixo polar com detalhes cristalinos",
	"titânio escovado e pulso violeta", "madeira esmeralda com incrustações serpentinas", "maple sakura e aço acetinado", "obsidiana ondulada com prata negra", "carbono azul e brasão geométrico",
	"madeira solar com núcleo de carbono", "ébano rosé e madrepérola fumê", "freixo nórdico com couro cinza", "nogueira imperial com padrão cobra", "maple oceânico em degradê profundo",
	"fibra elétrica com matriz ciano", "mogno histórico e ouro champanhe", "laca rubi com escamas de vidro", "ébano noturno e marfim sintético", "carbono vermelho de resposta rápida",
	"maple celestial e resina turquesa", "granito visual com núcleo leve", "nogueira fênix e filigrana dourada", "carbono real com coroa discreta", "cromo nebuloso e detalhes cósmicos",
	"ébano samurai com tramas vermelhas", "pérola Artemis e liga lunar", "carbono magma com veios incandescentes", "fibra azul infinita e aros de safira", "edição de campeonato em ébano, platina e ouro"
]

const NPC_NAMES_EXTRA: Array[String] = [
	"Amaro Quinn", "Joana Brasa", "Kai Wells", "Tânia Ramires", "Mateo Navarro",
	"Íris Volt", "Yuri Park", "Leandra Flux", "Nadir Cole", "Eva Lin",
	"Álvaro Méndez", "Felícia Groove", "Simão Rossi", "Jamila Reed", "Pietro Voss",
	"Nuno Aster", "Luísa Zenith", "Kenzo Dawn", "Samir Cloud", "Freya North",
	"Valentim Ace", "Andreia Onyx", "Carlos Bell", "Diana Crown", "Soren Gold",
	"Nia Vector", "Pavel Storm", "Amina Shade", "Ren Ito", "Mara Crown"
]

const NPC_PERSONALITIES_EXTRA: Array[String] = [
	"arqueólogo de jogadas", "especialista em quebras", "defensor de precisão", "mestra das três tabelas", "leitor de ritmo",
	"engenheira de efeitos", "campeão de controle", "atacante de transição", "estatístico implacável", "minimalista digital",
	"restaurador de clássicos", "virtuose de combinações", "estrategista italiano", "jogadora de cadência", "colecionador de aberturas",
	"cartógrafo celeste", "especialista em distância", "mestre da bola branca", "calculista sereno", "defensora nórdica",
	"apostador disciplinado", "especialista em pressão", "leitor de adversários", "arquiteta de defesas", "campeão de sequências",
	"analista vetorial", "atacante de tempestade", "mestra das sombras", "técnico de contato", "campeã mundialista"
]

const NPC_CLUES_EXTRA: Array[String] = [
	"um giz antigo marcado com as iniciais da fundadora", "a ordem original das bolas na noite do blecaute", "uma fotografia escondida sob o trilho esquerdo", "três reflexões que apontam para a saída secreta", "o compasso musical ouvido antes das luzes caírem",
	"a assinatura elétrica gravada no gerador", "um mapa de posições salvo no terminal dois", "o horário em que o elevador desceu vazio", "uma coluna adulterada nas estatísticas da final", "o fragmento de código que liberou o camarote",
	"um negativo preservado dentro da jukebox", "a combinação registrada numa fita sem rótulo", "o sotaque da voz que ordenou o corte", "quatro batidas que formam a senha do arquivo", "a lista de tacos retirados antes do campeonato",
	"as coordenadas desenhadas pelas luzes do terraço", "a distância exata entre o gerador e a mesa", "uma marca de efeito deixada pela branca desaparecida", "o nome cifrado na previsão do tempo daquela noite", "pegadas de sola rara junto ao painel auxiliar",
	"uma ficha de aposta emitida depois do fechamento", "o depoimento do crupiê que recusou o envelope", "um gesto repetido pelo verdadeiro patrocinador", "a planta do cofre escondida no livro-caixa", "a sequência de pagamentos feita em moedas douradas",
	"o vetor que liga todas as câmeras desligadas", "o registro climático usado como álibi falso", "a identidade por trás da empresa Eclipse Norte", "a impressão microscópica no taco da final", "a confissão que encerra o pacto dos antigos campeões"
]

const POWERUPS: Array[Dictionary] = [
	{"id":"ball_in_hand", "name":"BOLA NA MÃO", "icon":"◎", "price":5000, "color":"#62efe1", "description":"Reposicione livremente a bola branca antes da próxima tacada."},
	{"id":"precision_line", "name":"LINHA PRO", "icon":"⌁", "price":10000, "color":"#f2c451", "description":"Exibe a rota completa da bola-alvo durante a próxima tacada."},
	{"id":"control_boost", "name":"CONTROLE TOTAL", "icon":"✦", "price":18000, "color":"#bd79ff", "description":"Aumenta força, efeito e controle na próxima tacada."}
]

const CUE_COLORS: Array[String] = ["#b67b3d","#174f99","#682e55","#37207f","#111522","#9d382b","#d7cfb7","#186bb0","#9d6636","#6c3b8f","#b58a32","#87512e"]
const CUE_ACCENTS: Array[String] = ["#54e4ef","#78e8ff","#e0ad52","#cf79ff","#36e3db","#ff9d58","#ffffff","#5cc8ff","#e6b96e","#ff71dc"]
const SPECIAL_CUES: Array[Dictionary] = [
	{
		"id":"personal_rose_wings",
		"name":"ASAS DE ROSA",
		"sprite_index":64,
		"texture_path":"res://assets/cues/personal_rose_wings.png",
		# A largura visível das asas equivale a cerca de 19% do comprimento.
		# O puxador usa este dado para encaixar a arte sem distorção.
		"power_preview_width_ratio":0.19,
		# O conteúdo visível fica 0,58% abaixo do centro geométrico do PNG.
		# A compensação mantém a haste sobre o eixo da mira e do puxador.
		"visual_cross_center_ratio":0.0058,
		"rarity":"EXCLUSIVO",
		"price":0,
		"power":1.20,
		"aim":1.25,
		"spin":1.25,
		"control":1.24,
		"color":"#f49ab4",
		"accent":"#59cfff",
		"motif":"fitas de cetim, filigranas douradas, gemas azuis e asas rosadas",
		"description":"Asas de Rosa apresenta fitas de cetim, filigranas douradas, gemas azuis e asas rosadas. Construção exclusiva com força, precisão, efeito e controle de nível máximo.",
	}
]

static var _cue_cache: Array[Dictionary] = []
static var _npc_cache: Array[Dictionary] = []

static func cues() -> Array[Dictionary]:
	if not _cue_cache.is_empty():
		return _cue_cache
	var all_names: Array[String] = CUE_NAMES.duplicate()
	all_names.append_array(CUE_NAMES_EXTRA)
	var all_motifs: Array[String] = CUE_MOTIFS.duplicate()
	all_motifs.append_array(CUE_MOTIFS_EXTRA)
	for index in range(all_names.size()):
		var tier := mini(floori(float(index) / 13.0), 4)
		var progress := float(index) / float(all_names.size() - 1)
		_cue_cache.append({
			"id":"cue_%02d" % index if index > 0 else "aurora", "name":all_names[index],
			"sprite_index":index,
			"rarity":["COMUM","REFINADO","PROFISSIONAL","ELITE","LENDÁRIO"][tier],
			"price":EconomyBalance.cue_price(index),
			"power":lerpf(0.90, 1.20, progress), "aim":lerpf(0.92, 1.25, progress),
			"spin":lerpf(0.82, 1.25, progress), "control":lerpf(0.94, 1.24, progress),
			"color":CUE_COLORS[index % CUE_COLORS.size()], "accent":CUE_ACCENTS[index % CUE_ACCENTS.size()],
			"motif":all_motifs[index],
			"description":"%s apresenta %s. Construção %s com resposta %s." % [all_names[index], all_motifs[index], ["equilibrada","refinada","profissional","de elite","lendária"][tier], ["suave","estável","rápida"][index % 3]]
		})
	for special_cue: Dictionary in SPECIAL_CUES:
		var shop_cue := special_cue.duplicate(true)
		shop_cue.price = EconomyBalance.cue_price(_cue_cache.size())
		_cue_cache.append(shop_cue)
	return _cue_cache

static func npcs() -> Array[Dictionary]:
	if not _npc_cache.is_empty():
		return _npc_cache
	for index in range(60):
		var is_extra := index >= 30
		var content_index := index - 30 if is_extra else index
		var district_index := floori(float(content_index) / 5.0)
		var slot := (content_index % 5) + (5 if is_extra else 0)
		var region_data := REGIONS[district_index]
		var player_replies: Array = StoryContent.player_responses(index)
		var npc_name: String = NPC_NAMES_EXTRA[content_index] if is_extra else NPC_NAMES[index]
		var personality: String = NPC_PERSONALITIES_EXTRA[content_index] if is_extra else NPC_PERSONALITIES[index]
		var intro_source: String = StoryContent.EXTRA_INTROS[content_index] if is_extra else NPC_INTROS[index]
		var story_source: String = StoryContent.EXTRA_STORY_BEATS[content_index] if is_extra else NPC_STORY_BEATS[index]
		var reveal_source: String = StoryContent.EXTRA_REVEALS[content_index] if is_extra else NPC_REVEALS[index]
		var intro := StoryContent.narrative_text(index, "intro", intro_source)
		var story := StoryContent.narrative_text(index, "story", story_source)
		var reveal := StoryContent.narrative_text(index, "reveal", reveal_source)
		var profile := StoryContent.profile(index)
		var match_mode: StringName = StoryContent.mode_for(district_index, slot)
		var challenge: String = StoryContent.challenge(index)
		# Cada rival usa um taco estável e exclusivo. A distribuição acompanha os
		# distritos, sem depender do taco que o jogador equipou.
		var rival_cue_index := district_index * 10 + slot + 5
		var rival_cue_id := "cue_%02d" % rival_cue_index
		_npc_cache.append({
			"id":"n%02d" % index, "name":npc_name, "portrait":index,
			"region_id":region_data.id, "personality":personality,
			"cue_id":rival_cue_id,
			"role":profile.role, "presentation":profile.presentation, "relations":profile.relations,
			"clue_id":profile.clue_id, "secret_level":profile.secret_level,
			"match_context":profile.match_context, "match_objective":profile.match_objective,
			"difficulty":region_data.difficulty, "rank":slot + 1,
			"match_mode":match_mode, "mode_label":StoryContent.mode_label(match_mode),
			"intro":intro,
			"dialogue":[intro, story, challenge],
			"conversation":[
				{"speaker":npc_name, "text":intro},
				{"speaker":"VOCÊ", "text":player_replies[0]},
				{"speaker":npc_name, "text":story},
				{"speaker":"VOCÊ", "text":player_replies[1]},
				{"speaker":npc_name, "text":challenge},
			],
			"win":reveal,
			"loss":StoryContent.loss(index, npc_name, String(region_data.name)),
			"choice":StoryContent.choice_for_npc("n%02d" % index),
			"reward":int(region_data.reward) + slot * EconomyBalance.STORY_RANK_STEP
		})
	return _npc_cache

static func region(id: String) -> Dictionary:
	for item in REGIONS:
		if item.id == id:
			return item
	return REGIONS[0]

static func cue(id: String) -> Dictionary:
	for item in cues():
		if item.id == id:
			return item
	return cues()[0]

static func owned_cues(unlocked_ids: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in cues():
		if unlocked_ids.has(String(item.id)):
			result.append(item)
	return result

static func npc(id: String) -> Dictionary:
	for item in npcs():
		if item.id == id:
			return item
	return npcs()[0]

static func npcs_for_region(region_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in npcs():
		if item.region_id == region_id:
			result.append(item)
	return result

static func region_progress(item: Dictionary, defeated_npcs: Array) -> int:
	var progress := 0
	for npc_id in item.get("npc_ids", []):
		if defeated_npcs.has(String(npc_id)):
			progress += 1
	return progress

static func is_region_completed(item: Dictionary, defeated_npcs: Array) -> bool:
	var npc_ids: Array = item.get("npc_ids", [])
	return not npc_ids.is_empty() and region_progress(item, defeated_npcs) == npc_ids.size()

static func region_index(item: Dictionary) -> int:
	var item_id := String(item.get("id", ""))
	for index in range(REGIONS.size()):
		if String(REGIONS[index].id) == item_id:
			return index
	return 0

static func is_region_unlocked(item: Dictionary, defeated_npcs: Array) -> bool:
	var index := region_index(item)
	return index == 0 or is_region_completed(REGIONS[index - 1], defeated_npcs)

static func is_npc_unlocked(item: Dictionary, defeated_npcs: Array) -> bool:
	var region_data := region(String(item.get("region_id", "")))
	if not is_region_unlocked(region_data, defeated_npcs):
		return false
	var roster := npcs_for_region(String(region_data.id))
	if roster.is_empty():
		return false
	var roster_index := clampi(int(item.get("rank", 1)) - 1, 0, roster.size() - 1)
	return roster_index == 0 or defeated_npcs.has(String(roster[roster_index - 1].id))

static func next_region(item: Dictionary) -> Dictionary:
	var index := region_index(item) + 1
	return REGIONS[index] if index < REGIONS.size() else {}

static func furthest_unlocked_region(defeated_npcs: Array) -> Dictionary:
	var result: Dictionary = REGIONS[0]
	for item in REGIONS:
		if not is_region_unlocked(item, defeated_npcs):
			break
		result = item
	return result
