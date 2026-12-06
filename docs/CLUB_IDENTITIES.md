# Banco editável, clubes, uniformes e jogadores

## Objetivo

A partir da `0.1.1.14`, o Tática Manager separa os **IDs internos permanentes** da apresentação editável do banco. Os clubes base usam `br-club-001` até `br-club-040` desde 0.1.1.178 (A: 001–020; B: 021–040); esses IDs não devem ser renomeados pelo editor ou por pacotes comunitários.

O editor pode alterar os dados-base usados para novas carreiras: nome/apelido/sigla do clube, estádio, três uniformes, ícone/escudo, elenco e jogadores livres. Cada jogador também mantém um `Player.id` permanente.

## Editor do banco

Na Central de Carreiras, **Editor do banco** modifica o pacote padrão das próximas carreiras. Em uma carreira existente, **Editar banco da carreira** permite alterar os dados visíveis/base, mas preserva a quantidade e os IDs dos jogadores daquele save para não quebrar histórico, contratos, partidas ou referências persistidas.

Por clube, o editor oferece:

- nome completo, apelido e sigla;
- estádio, capacidade e preço do ingresso;
- uniforme 1, 2 e 3;
- ícone/escudo local em PNG, JPG ou WebP, armazenado em Base64;
- elenco entre 20 e 30 jogadores.

O banco também possui um menu separado de **Jogadores livres**.

## Uniformes

Cada uniforme usa `ClubKit` e não depende de uma imagem pronta. Os campos são `primaryHex`, `secondaryHex`, `accentHex`, `shortsHex`, `socksHex` e `pattern`.

Padrões aceitos: `solid`, `verticalStripes`, `horizontalStripes`, `sash`, `halves` e `gradient`.

Essa estrutura mantém a identidade visual desacoplada do Match Engine. O motor da partida continua responsável pela lógica; Flame apenas representa os dados visuais. O uniforme 1 também alimenta as cores principais já consumidas pela representação atual, enquanto os três kits ficam persistidos para evolução visual futura.

## Jogadores

O editor de jogador permite alterar:

- nome, sobrenome e nome exibido;
- nascimento, idade e nacionalidade;
- número da camisa;
- posição principal e posições secundárias;
- pé preferido;
- altura e peso;
- overall e potencial;
- valor de mercado;
- salário e temporada final do contrato;
- atributos técnicos, físicos, mentais e de goleiro;
- perfil visual 2D.

Existe uma ação para recalcular o overall usando o `OverallCalculator` existente.

Os índices do perfil visual seguem os mesmos limites do gerador atual: `skinTone 0..5`, `hairStyle 0..7`, `hairColor 0..4`, `bodyType 0..3`, `bootStyle 0..5` e `visualHeight 0.5..1.5`.

A partir da `0.1.1.28`, os rostos 2D não adicionam novos campos persistidos. `skinTone`, `hairStyle` e `hairColor` continuam editáveis por esse perfil, enquanto formato do rosto, olhos, sobrancelhas, nariz, boca, barba, bigode e pequenos detalhes são derivados de forma determinística do `Player.id`. Assim, o mesmo atleta mantém a identidade entre telas e save/load sem aumentar o schema.

Lesão, cartões, condição, fadiga, moral, estatísticas e histórico são estado de carreira. Em um save existente, uma importação/edição de dados-base não apaga esses estados transitórios.

## Formato comunitário v3

O importador aceita `.json`, `.tmclubs`, `.tmpack` ou `.xml` no formato `tatica-manager-clubs`, atualmente na versão `3`. Pacotes das versões 1 e 2 continuam aceitos; a versão 3 acrescenta técnicos no mesmo pacote, sem trocar os IDs permanentes. A extensão `.tmpack` é uma forma amigável de selecionar o mesmo JSON validado pela Central de Edição.

Estrutura resumida:

```json
{
  "format": "tatica-manager-clubs",
  "version": 3,
  "name": "Minha liga",
  "author": "Comunidade",
  "clubs": [
    {
      "id": "br-club-001",
      "name": "Capital Paulista FC",
      "nickname": "Capital",
      "shortName": "CPT",
      "stadium": {
        "name": "Estádio da Capital",
        "capacity": 42000,
        "ticketPrice": 50
      },
      "homeKit": {
        "primaryHex": 4289724443,
        "secondaryHex": 4294967295,
        "accentHex": 4294967295,
        "shortsHex": 4289724443,
        "socksHex": 4294967295,
        "pattern": "solid"
      },
      "iconBase64": "...",
      "players": [
        {
          "id": "player-id-permanente",
          "firstName": "Rafael",
          "lastName": "Silva",
          "displayName": "Rafael Silva",
          "birthDate": "2001-05-12T00:00:00.000",
          "age": 25,
          "nationality": "Brasil",
          "primaryPosition": "MC",
          "secondaryPositions": ["MEI"],
          "preferredFoot": "right",
          "heightCm": 178,
          "weightKg": 74,
          "shirtNumber": 8,
          "overall": 76,
          "potential": 81,
          "technical": {"finishing": 65, "passing": 80, "crossing": 72, "control": 79, "dribbling": 74, "tackling": 67},
          "physical": {"speed": 72, "acceleration": 73, "strength": 68, "stamina": 82, "agility": 75},
          "mental": {"positioning": 76, "vision": 80, "decision": 77, "concentration": 74, "leadership": 71},
          "goalkeeper": {"reflexes": 20, "positioning": 20, "saving": 20, "rushingOut": 20, "aerial": 20},
          "marketValue": 9000000,
          "contract": {"salary": 180000, "endSeason": 2028},
          "visual": {"skinTone": 2, "hairStyle": 1, "hairColor": 0, "bodyType": 1, "visualHeight": 1.0, "bootStyle": 2}
        }
      ]
    }
  ],
  "freeAgents": []
}
```

Os campos de estado (`morale`, `condition`, `fatigue`, `injury`, `discipline`, `stats`, `history`, `listed`) podem aparecer no JSON serializado, mas em uma carreira existente os dados transitórios atuais do save têm precedência.

## Validação e segurança lógica

Um pacote para o banco padrão precisa conter todos os 40 IDs permanentes ou os 20 de uma divisão completa, uma vez cada. Uma importação parcial preserva a outra divisão e os livres. Para uma carreira existente, os IDs continuam restritos ao save. O importador rejeita IDs de clube desconhecidos/duplicados, IDs de jogador duplicados, campos fora dos limites, nomes/siglas duplicados, elencos menores que 20 ou maiores que 30 e bancos com mais de 150 jogadores livres.

Ícones aceitos são PNG, JPG/JPEG ou WebP, com até **256 KiB por clube**, dimensões entre **32 × 32 e 1024 × 1024 px** e proporção máxima **2:1** em qualquer orientação. A assinatura/dimensões são verificadas tanto ao escolher a imagem no editor quanto na normalização do engine. Se um bitmap não puder ser renderizado, `ClubBadge` mantém a sigla como fallback. O arquivo comunitário tem limite de 8 MiB no seletor e não contém código executável. Uma string vazia de `iconBase64` representa remoção explícita do escudo e é preservada no JSON de importação/exportação.

Para **novas carreiras**, o banco padrão pode adicionar/remover jogadores e definir a estrutura completa dos elencos. Para **carreiras existentes**, o conjunto global de `Player.id` precisa permanecer exatamente o mesmo; os jogadores podem ser editados e reorganizados sem invalidar referências históricas.

## Arquivos de exemplo

- `docs/EXEMPLO_PACOTE_CLUBES.json`: pacote mínimo fictício compatível com o importador atual e versões anteriores.
- `docs/BANCO_TESTE_NOMES_REAIS.json`: pacote local de desenvolvimento com nomes de clubes/estádios reais para testes. Ele não é parte do banco distribuído pelo jogo e não inventa elencos reais; jogadores omitidos são mantidos pelo fallback do editor.

### Pacote separado de jogadores

O menu de elenco também aceita `.json`, `.tmplayers` ou `.xml` no formato `tatica-manager-players` versão `1`, útil para comunidades compartilharem somente um elenco ou uma lista de livres. O arquivo é validado dentro do banco atual antes de ser aplicado:

```json
{
  "format": "tatica-manager-players",
  "version": 1,
  "name": "Elenco comunitário",
  "author": "Comunidade",
  "players": [
    { "id": "player-id-permanente", "...": "demais campos de Player" }
  ]
}
```

Para um clube, a lista precisa resultar em 20 a 30 atletas. Em uma carreira existente, os IDs precisam continuar exatamente iguais aos atuais daquele elenco/lista; no banco padrão é permitido montar uma estrutura nova antes de criar a carreira.

## Seleção na nova carreira — 0.1.1.15

O mesmo `iconBase64` validado pelo editor é consumido por `ClubBadge` na seleção da nova carreira. Os cards são organizados em duas colunas e mostram nome, overall/estrelas e orçamento. A identidade é aplicada por `ClubIdentityEngine.applyIdentityToClub`, evitando uma segunda regra para estádio, cores, escudo ou uniformes.


## Melhorias do editor — 0.1.1.17

A navegação do editor usa o mesmo catálogo da criação de carreira: **País > Campeonato > Série > Clubes**. O catálogo fica em `lib/data/competition_catalog.dart`; a UI apenas navega pelos níveis e não duplica IDs de competição/clube.

As cores dos três uniformes podem ser escolhidas visualmente por canais RGB ou digitadas manualmente. O campo manual recebe `RRGGBB`, remove `#` quando informado, ignora caracteres inválidos e normaliza em maiúsculas antes de persistir o valor ARGB já usado por `ClubKit`.

O editor de jogador usa calendário para nascimento e formatação monetária brasileira para salário (`R$ 1.234.567`) durante a digitação. A persistência continua usando `DateTime`/inteiro; a formatação pertence somente à camada de entrada.

A seleção de escudo é iniciada por um `AlertDialog` central. Depois de escolher **Escolher imagem**, o seletor nativo de arquivos do sistema operacional é aberto; sua posição/aparência final é controlada pelo Android/iOS, não pelo Flutter.

### XML e codificação

Além de JSON/`.tmclubs`/`.tmplayers`, a importação aceita `.xml` com raízes:

- `<tatica-manager-clubs version="3">` para banco completo atual (versões 1/2 continuam aceitas);
- `<tatica-manager-players version="1">` para pacote separado de atletas.

O conteúdo XML espelha a estrutura dos objetos JSON. O decoder reconhece BOM UTF-8/UTF-16, declaração `encoding`, UTF-8 estrito e fallback para Windows-1252/Latin-1. Isso preserva acentos e símbolos como `‰`, `~`, aspas tipográficas e travessões. Caracteres reservados do próprio XML, como `&`, continuam precisando ser escapados de acordo com o padrão XML.


## Renderização de escudo personalizado — 0.1.1.46

Quando `iconBase64` existe e passa pela validação, `ClubBadge` e o preview do editor usam `Image.memory` com `BoxFit.contain`, padding interno e fundo neutro. A cor primária do clube deixa de ser desenhada atrás do bitmap importado; áreas transparentes permanecem visualmente neutras e a proporção original é preservada sem esticar o escudo. O fallback por sigla/cores continua válido quando não há imagem renderizável.


## Técnicos no pacote v3 — 0.1.1.56

O formato continua sendo `tatica-manager-clubs`; a versão 3 apenas acrescenta a coleção opcional `managers` (também aceita `coaches` na leitura por compatibilidade de importação). Não existe um segundo formato exclusivo para técnicos. O mesmo pacote pode transportar clubes, elencos, jogadores livres e técnicos.

Cada técnico usa `ManagerProfile` e deve manter `id` estável. `currentClubId` referencia um `Club.id` existente ou fica ausente para técnico livre. A validação rejeita IDs duplicados, clubes desconhecidos e mais de um técnico associado ao mesmo clube. Nome, foto e atributos profissionais podem mudar sem alterar o ID. Arquivos exportados pela Central de Edição podem ser reimportados pelo próprio aplicativo.

## Pack separado de escudos — 0.1.1.62

A Central de Edição aceita também um arquivo dedicado apenas a escudos, sem importar ou sobrescrever nomes, elencos, técnicos, estádio, uniformes ou outros dados do clube.

O formato é `tatica-manager-logos` versão `1`, aceito em `.tmlogos` ou `.json`. A associação é feita **exclusivamente pelo ID permanente do clube**, nunca pelo nome exibido. Isso permite trocar o nome de um clube ou importar um banco comunitário sem perder o vínculo do escudo.

O pack pode ser parcial: de 1 até a quantidade de clubes do banco atual (40 no banco padrão atual). Clubes que não aparecem no arquivo permanecem exatamente como estavam. IDs desconhecidos ou repetidos fazem a importação ser rejeitada antes de qualquer alteração.

Estrutura:

```json
{
  "format": "tatica-manager-logos",
  "version": 1,
  "name": "Escudos Brasil 2026",
  "author": "Comunidade",
  "logos": [
    {
      "clubId": "br-club-001",
      "label": "Nome apenas para conferência humana",
      "iconBase64": "..."
    }
  ]
}
```

`label` é opcional e serve somente para ajudar a pessoa a conferir o conteúdo do pack. O jogo **não usa esse nome para localizar o clube**. A chave real continua sendo `clubId`.

Cada imagem reutiliza a mesma validação do editor individual: PNG, JPG/JPEG ou WebP, até 256 KiB, de 32 × 32 a 1024 × 1024 px e proporção máxima 2:1. O arquivo completo possui limite de 8 MiB.

Ao importar, a Central de Edição apresenta uma prévia `escudo atual → escudo novo`, junto do nome atual do clube e de seu ID. Somente depois da confirmação os escudos entram no banco em edição; a persistência definitiva continua ocorrendo pelo botão **Salvar alterações**. Isso funciona tanto no banco padrão quanto no banco de uma carreira existente, sem alterar o schema do save, porque `iconBase64` já fazia parte de `ClubIdentity`/`Club`.

Um exemplo importável com dois escudos está em `docs/EXEMPLO_PACK_ESCUDOS.json`.


## Pacote completo e técnicos — 0.1.1.63

A Central de Edição apresenta o formato `tatica-manager-clubs` v3 como **pacote completo**. O mesmo conteúdo pode ser selecionado com extensão `.tmclubs`, `.json` ou `.tmpack`; `.tmpack` é apenas uma extensão amigável para o JSON validado existente, não cria um schema paralelo.

Antes de carregar, a interface resume quantos **clubes, jogadores, técnicos e escudos** serão importados. Técnicos continuam em `managers` (ou `coaches` na leitura) e cada escudo continua no `iconBase64` do clube. Todas as associações importantes usam IDs permanentes. Em carreiras existentes, a proteção dos `Player.id` continua ativa.

Para quem deseja alterar somente imagens, `tatica-manager-logos` v1 permanece disponível em **Importar somente escudos**. Assim um pack completo pode atualizar nomes/elencos/técnicos/escudos de uma vez, enquanto um pack visual não toca nos demais dados.

## Série B — fundação do banco e regulamento (0.1.1.178)

- Catálogo brasileiro com 40 IDs permanentes: Série A 001–020, Série B 021–040. Dados padrão fictícios, 24 jogadores por clube e 40 técnicos fictícios. O gerador da B usa uma semente separada para preservar os IDs originais da A e dos jogadores livres.
- `LeagueDivisionRules` descreve nível, destinos de acesso/rebaixamento e confrontos de playoff de forma independente dos participantes. Para 2026: dois acessos diretos, 3º x 6º e 4º x 5º em ida e volta, quatro rebaixamentos. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/brasileirao-serie-b-comeca-com-novo-formato (20/03/2026).
- Editor padrão navega entre divisões, importa a Série A, os nomes da B ou ambas. O pacote B contém somente nomes/siglas de clubes da temporada inicial de 2026; jogadores, técnicos, estádios e atributos permanecem fictícios ou personalizados. Não há escudos oficiais novos. Importação parcial aceita somente uma divisão completa e preserva a outra, os técnicos não substituídos e os jogadores livres. Importação conjunta mantém os elencos e livres já distribuídos na A.
- `upgradeStoredDefaultPack` amplia bancos padrão antigos de 20 para 40 clubes, preservando dados personalizados e resolvendo colisões de nomes/siglas nos novos clubes. Saves existentes não são expandidos nem migram de schema.
- A Série B aparece no seletor de ligas como **em preparação**; `activationPendingReason` bloqueia sua ativação esportiva até o motor de playoffs e movimentação entre divisões estar pronto. A Série A segue jogável nos mesmos presets. Não houve mudança no Match Engine, regras financeiras/transferências, SDK, workflow ou assinatura.
- Próxima entrega 0.1.1.179 (versionCode 180): calendário completo da B, seleção de clube jogável, motor de playoffs, troca de participantes entre A e B, comportamento explícito enquanto Série C não existir, testes de temporada e revisão das referências à divisão original. Finanças e metas específicas por divisão continuam para etapa seguinte; não ativar se impedirem uma carreira consistente.
- Validação desta entrega: testes Dart de fundação adicionados, versão e estrutura dos dados verificadas localmente; Flutter/Dart não disponíveis neste ambiente. Análise estática, suíte de testes e APK dependem do CI. Nenhum log de erro novo foi anexado.

## Série C — fundação (0.1.1.182)

- Catálogo nacional com 60 clubes: A 001–020, B 021–040, C 041–060. São 1.440 atletas de clubes (24 por clube), 28 livres no padrão e 60 técnicos fictícios. Semente da C independente mantém geração anterior. Bancos padrão completos de 20 ou 40 clubes são ampliados preservando personalizações; carreiras existentes não são expandidas.
- Importação opcional `assets/data/brasileirao_serie_c_2026.tmpack` contém somente nomes e siglas, sem escudos ou elencos oficiais. Editor permite A, B, C, A+B ou todas; a união de divisões completas é validada globalmente e preserva divisões não selecionadas.
- Regulamento de referência CBF 2026: 20 clubes, turno único de 19 rodadas, grupos de acesso com posições [1,4,5,8] e [2,3,6,7], seis rodadas em cada grupo, dois acessos por grupo e final de ida e volta entre líderes; dois descensos previstos. São 216 partidas (190+24+2). Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/jogosdehoje-copa-brasil/a/cbf-realiza-conselho-tecnico-da-serie-c-de-2026 e https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_C_2026_f894bdfed3.pdf (Anexos A/B).
- `PromotionGroupRules` e `openingLeagueFormat` apenas descrevem o formato. `plannedParticipantCounts` registra 24 clubes em 2027 e 28 em 2028, sem executar expansão. Não foi implementada mudança de regulamento por ano nem entrada de clubes da D. A C permanece bloqueada no planejador e gerador, portanto A/B seguem com 40 clubes jogáveis e sem descenso efetivo da B. Finanças da C e critérios oficiais de desempate ainda pendentes.
- Validação local: metadados, ícones, dados JSON/IDs e integridade ZIP. Testes Dart acrescentados e ajustados, não executados por falta de Flutter/Dart. Sem logs novos do CI. Próxima 0.1.1.183 (versionCode 184): motor de turno único, quadrangulares e final, acesso B/C e carregamento transitivo das divisões; decidir transição plurianual sem excluir clubes. Não ativar antes de garantir virada de temporada consistente.

## Histórico: Série B — estabilidade e auditoria (0.1.1.181)

- Desempate por confronto direto considera somente a fase regular. Resultados dos playoffs não alteram a ordem da tabela nem os participantes usados no acesso. A abertura pelo SQLite recalcula as classificações derivadas de saves com playoffs, sem modificar resultados, contratos ou schema.
- A geração dos playoffs é idempotente e recupera pernas futuras ausentes pelos IDs originais, sem inventar resultados históricos. O vencedor exige uma ida e uma volta com mandos corretos. A fase conta rodadas completas, não partidas individuais; a classificação mostra os acessos confirmados dos playoffs.
- Indexação de clubes e fixtures na simulação CPU, agrupamento de jogos por rodada na reconstrução de estado e geração do segundo turno sem varredura repetida. Sem benchmark de tempo ou memória. O modo segundo plano continua usando o MatchEngine completo para preservar eventos, cartões e estatísticas, sem apresentação Flame.
- Disciplina continua compartilhada entre fase regular e playoffs da mesma liga e isolada das demais. Mantida a regra disciplinar simulada existente; critérios oficiais adicionais (cartões/sorteio) e eventual zeragem específica de fase não foram implementados. Não houve alteração na economia, pacotes de nomes, workflow, SDK ou schema.
- Testes Dart adicionados para classificação, recuperação futura de fixtures, validação de mandos, disciplina e duas viradas consecutivas com placares sintéticos. Não equivalem a simulação completa nem benchmark. Sem Flutter/Dart neste ambiente; análise estática, testes e APK pendentes no CI. Saves com resultados históricos faltando não são reparados automaticamente. Série C permanece desativada, sem descenso efetivo da B. Próxima proposta: 0.1.1.182 (versionCode 183), fundação da Série C após confirmação do CI.

## Histórico: Série B — integração administrativa (0.1.1.180)

- `LeagueEconomyRules` no catálogo define valores simulados de TV, premiação, novos contratos comerciais e percentuais do orçamento. Série A conserva os valores de TV, premiação e patrocínio. Série B: TV R$ 100–200 mil por rodada (torcida e posição), prêmio R$ 500 mil–3 milhões pela tabela regular e novos patrocínios a 45% do valor de referência da A. São parâmetros de equilíbrio, não dados oficiais.
- A premiação fecha cada liga carregada uma vez na transição de temporada, após as partidas exigidas, sem somar playoffs à classificação. Jogos extras mantêm a receita de estádio sem duplicar cotas regulares. Contratos comerciais ativos não são reprecificados ao mudar de divisão; novos contratos e propostas usam a divisão atual.
- No início da carreira e na virada anual, limite inicial de transferências da B é de 35% do caixa livre mais reservas já assumidas, sem aumentar autorizações ou alterar saldos. O orçamento departamental prioriza folha (45% do restante), estádio 14%, base 15%, estrutura 10% e operações o restante. A diretoria pode redistribuir os limites pelo painel existente. Os demais controles de caixa continuam válidos.
- Metas da B derivadas de reputação relativa: acesso direto para os dois favoritos, playoffs para os quatro seguintes, posições intermediárias ou top 16 para os demais. A Série C ainda não está ativa; não há descenso da B. Não se alteram contratos dos jogadores, elencos nem saves antigos automaticamente. Campo opcional de rótulo da meta mantém leitura dos saves anteriores.
- Validação: metadados, ícones e ZIP via verificadores locais; testes Dart de regressão incluídos, mas não executados sem SDK. Próxima 0.1.1.181 (versionCode 182): estabilidade, desempenho, disciplina e auditoria de carreiras longas; verificar logs do CI e economia de vários anos antes da Série C.

## Histórico: Série B — integração esportiva (0.1.1.179)

- Novas carreiras criadas pela interface carregam ambas as divisões; modo rápido mantém a outra em segundo plano. A seleção de clubes oferece as duas séries. A API legada de criação sem configuração explícita da Série A mantém o mundo original de 20 clubes, para compatibilidade; saves antigos não recebem clubes adicionais automaticamente.
- Calendário simulado: Série B inicia em 21 de março, com 38 rodadas e quatro partidas de playoff após a fase regular. O motor usa os IDs persistidos, não os participantes originais. Os playoffs 3º x 6º e 4º x 5º têm volta na casa do melhor colocado; empate agregado favorece a melhor campanha. Fonte: https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/brasileirao-serie-b-comeca-com-novo-formato e https://www.uol.com.br/esporte/futebol/ultimas-noticias/2026/11/20/playoffs-serie-b-criterios-desempate.amp.htm. Datas fictícias, não reprodução da tabela oficial.
- Os playoffs não alteram a classificação regular. Quatro acessos e quatro descensos entre A e B na virada; os quatro últimos da B permanecem temporariamente enquanto C não estiver carregada. Divisão do usuário acompanha a nova composição e a liga atual fica completa. Jogos extras usam contabilidade de partidas adicionais; não geram rodada extra de mercado.
- Finanças específicas da B, premiação, critérios adicionais de desempate da fase regular, disciplina específica dos playoffs, balanceamento, revisão de todas as telas e torneios seguintes permanecem pendentes. A B usa as regras financeiras regulares existentes, sem premiação anual específica nesta versão. Sem mudança de schema ou workflow.
- Validação: verificadores Python de metadados, ícones e integridade ZIP; testes Dart adicionados, sem execução Flutter/Dart ou APK neste ambiente. Próxima 0.1.1.180, versionCode 181: integração administrativa e financeira, auditoria da disciplina e validação de CI.



## Série D — fundação modular (0.1.1.186)

- Banco nacional: 156 clubes cadastrados, 60 ainda jogáveis. D usa IDs 061–156, 2.304 novos atletas e 96 técnicos fictícios. Total de 3.744 atletas de clubes e 28 livres no banco padrão. Semente própria preserva A/B/C e os livres. Bancos completos antigos de 20, 40 ou 60 clubes recebem os novos IDs sem substituir personalizações; saves não são expandidos.
- Regulamento de 2026: 96 participantes, 16 grupos de seis, 10 rodadas, 480 jogos iniciais; quatro classificados por grupo. 64, 32, 16, 8, 4 e 2 participantes nas fases eliminatórias; playoffs paralelos com quatro eliminados nas quartas. São 610 jogos ao todo e seis acessos. `GroupKnockoutRules` descreve os formatos e cotas, `GroupKnockoutScheduleEngine` gera apenas o calendário inicial e pares da segunda fase na ordem B01–B32. Datas são simuladas, não tabela oficial. O REC (arts. 13–21, anexo B) prevê pênaltis no mata-mata principal; art. 21 tem regra específica para playoffs, vantagem da melhor campanha após empate por pontos e saldo. Essa distinção está cadastrada, mas ainda não executada.
- Pacote opcional `brasileirao_serie_d_2026.tmpack` usa nomes com UF para distinguir homônimos; siglas adaptadas para evitar duplicatas. Sem escudos, atletas ou valores oficiais. Editor importa D isoladamente ou A+B+C+D, e restaura nomes genéricos de uma divisão preservando o restante do banco. Os dados econômicos de clubes e atletas são fictícios. Cotas por fase da CBF de março de 2026 são referências cadastradas, ainda sem pagamentos.
- Fontes: https://stcbfsiteprdimgbrs.blob.core.windows.net/img-site/cdn/REC_Brasileiro_Serie_D_2026_2def4ff8f2.pdf ; https://www.cbf.com.br/futebol-brasileiro/noticias/competicoes-ranking/a/cbf-divulga-grupos-da-serie-d-de-2026 ; https://www.cbf.com.br/futebol-brasileiro/noticias/undefined/capital-x-goiania/com-aumento-nas-cotas-de-participacao-cbf-realiza-conselho-tecnico-da-nova-serie-d .
- D permanece bloqueada para carreiras e para o gerador principal até integração de fases, classificação, pênaltis, calendário global, finanças, acesso C/D e reposição de participantes via estaduais ou regra provisória explícita. C continua com 20 clubes. Não há alteração de esquema dos saves, workflow ou dependências. SDK 36 preservado. Não há novo log de erro anexado.
- Testes Dart adicionados: calendário por grupos, 32 pares, regras e migração/importação. Testes existentes do banco atualizados sem mudar a expectativa de 60 clubes ativos. Flutter/Dart e APK não executados (SDK ausente). Validação local Python de dados, metadados, ícones e ZIP. Próxima 0.1.1.187 (versionCode 188): motor esportivo da D, critérios de classificação, integração das fases e planejamento de transição C/D; não ativar até a virada ser segura.

## Correção de leitura SQLite no Android (0.1.1.199)

- Captura da etapa 2 da nova carreira: `Row too big to fit into CursorWindow`, consulta de `app_meta/default_club_identity_pack`. O pacote JSON inteiro era retornado em uma única coluna; saves completos tinham o mesmo risco. A versão instalada na captura não é identificável.
- `SqliteLargeTextReader` consulta o comprimento em bytes e lê fatias SQL de no máximo 128 KiB (`CAST AS BLOB`, `substr`), dentro de uma transação consistente. Reconstrói os bytes antes de decodificar UTF-8 e rejeita leituras incompletas. Aplica-se ao pacote padrão, demais valores de app_meta via loadAppValue, payload de carreira e leitura nas migrações V1/V2. A listagem permanece restrita a metadados. Sem alteração do schema SQLite v5, formatos JSON, escrita, dados existentes, dependências ou workflow. Não há limpeza automática nem truncamento de pacotes.
- Na nova carreira, o botão fica desabilitado durante o carregamento e oferece nova tentativa quando a leitura falha. Mantida a política anterior de decodificação de pacotes inválidos. Leitura em blocos reduz o tamanho por linha retornada, mas ainda reconstrói o JSON completo em memória; não elimina limites de RAM ou problemas de banco efetivamente corrompido.
- Executado `python3 tool/verify_sqlite_large_text.py` no SQLite local: recuperação byte a byte de JSON sintético de 5.131.538 bytes nos três caminhos de tabela, incluindo Unicode em fronteira de bloco, NULL, vazio, ausente, NUL e tamanho exato. Quatro testes Dart adicionados com executor simulado; Flutter/Dart não disponíveis, portanto análise, suíte, APK, teste do CursorWindow real e migrações Android pendentes. Testar atualização sobre instalação que reproduziu a falha, nova carreira e abertura de saves grandes, sem limpar dados. Fazer backup antes de atualizar.
- Copa Nacional segue experimental; nenhuma expansão esportiva nesta correção. Próxima 0.1.1.200 (versionCode 201): verificar CI, testar a leitura em Android e retomar validação da Copa antes do Mineiro.

