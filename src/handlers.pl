:- use_module(library(http/http_json)).
:- use_module(library(http/http_client)).

:- dynamic avaliacao/3.
:- dynamic perfil_ativo/1.
:- dynamic caminho_perfil_ativo/1.
:- dynamic assistiu/2.
:- dynamic anime/4, genero/2. 
:- discontiguous tratar_opcao/1.
:- dynamic popularidade_externa/2.
:- dynamic titulo_chave/2.
:- dynamic catalogo_carregado/0.

minimo_avaliacoes(2).       

% Define um novo perfil
criar_perfil(NomeAtom) :-
    atom_concat(NomeAtom, '.pl', NomeArquivo),
    atom_concat('../profiles/', NomeArquivo, CaminhoCompleto),

    retractall(assistiu(_, _)),
    retractall(perfil_ativo(_)),
    retractall(caminho_perfil_ativo(_)),

    assertz(perfil_ativo(NomeAtom)),
    assertz(caminho_perfil_ativo(CaminhoCompleto)),

    format('Perfil "~w" criado temporariamente. Será salvo ao sair.~n', [NomeAtom]).

/*
% Cria um arquivo .pl vazio identificado pelo nome inserido pelo usuário
criar_perfil(NomeAtom) :-
    % Cria o caminho para o arquivo .pl com o nome de usuário como identificador
    atom_concat(NomeAtom, '.pl', NomeArquivo),
    atom_concat('../profiles/', NomeArquivo, DirArquivo),

    % Abre o arquivo para escrita garantindo o fechamento seguro com setup_call_cleanup
    setup_call_cleanup(
        open(DirArquivo, write, Stream),
        (
            % Arquivo criado vazio
            true
        ),
        close(Stream)
    ),
    nl,
    write('Perfil criado com sucesso!'), nl
.
*/

% Verifica se já existe perfil com o nome de usuário inserido
    % Caso já haja, avisa que já existe perfil com esse nome e volta para o menu principal
    % Caso ainda não haja, chama o predicado de criação de perfil
verificar_arquivo_existente(NomeAtom, NomeArquivo, DirArquivo) :-
    (   exists_file(DirArquivo)
    ->  format('o arquivo "~w" já existe!~n', [NomeArquivo])
    ;   criar_perfil(NomeAtom)
    )   
.

salvar_perfil_ativo(CaminhoCompleto):-
    % Limpa o anterior e salva o átomo na base dinâmica
    retractall(caminho_perfil_ativo(_)),
    assertz(caminho_perfil_ativo(CaminhoCompleto))
.

salvar_perfil_em_disco :-
    (   caminho_perfil_ativo(CaminhoArquivo)
    ->  file_directory_name(CaminhoArquivo, Dir),
        make_directory_path(Dir),
        setup_call_cleanup(
            open(CaminhoArquivo, write, Stream),
            forall(
                assistiu(Titulo, Avaliacao),
                format(Stream, 'assistiu(~q, ~q).~n', [Titulo, Avaliacao])
            ),
            close(Stream)
        ),
        format('Dados salvos em "~w".~n', [CaminhoArquivo])
    ;   write('Nenhum perfil ativo para salvar no disco.'), nl
    ).

% _______________________________________________________________________________________________________________________
%    Tratando as opções de ação
% -----------------------------------------------------------------------------------------------------------------------

% Opção 0: Salvar e sair (por enquanto só sai, não salva)
tratar_opcao(0) :- 
    salvar_perfil_em_disco,
    write('Espero que goste da recomendação!'),
    nl
.

/*
% Opção 1: Criar perfil
tratar_opcao(1) :-
    write('Insira o nome de usuário: '), nl,
    read_line_to_string(user_input, NomeString),
    atom_string(NomeAtom, NomeString),

    atom_concat(NomeAtom, '.pl', NomeArquivo),
    atom_concat('../profiles/', NomeArquivo, DirArquivo),

    % Verifica se já existe um perfil salvo com esse nome de usuário
    verificar_arquivo_existente(NomeAtom, NomeArquivo, DirArquivo).
*/

% Opção 1: Criar perfil
tratar_opcao(1) :-
    write('Insira o nome de usuário: '), nl,
    read_line_to_string(user_input, NomeString),
    (   NomeString == ""
    ->  write('Nome de usuário não pode ser vazio.'), nl
    ;   atom_string(NomeAtom, NomeString),
        atom_concat(NomeAtom, '.pl', NomeArquivo),
        atom_concat('../profiles/', NomeArquivo, DirArquivo),
        (   exists_file(DirArquivo)
        ->  format('Aviso: já existe um arquivo "~w" no disco (será sobrescrito apenas se você salvar ao sair).~n', [NomeArquivo])
        ;   true
        ),
        criar_perfil(NomeAtom)
    ).

/*
% Opção 2: Carregar perfil
tratar_opcao(2) :-
    write('-------- CARREGAR PERFIL --------'), nl,
    
    (   exists_directory('../profiles')
    ->  directory_files('../profiles', TodosArquivos),
        include(eh_arquivo_pl, TodosArquivos, Perfis),
        (   Perfis == []
        ->  write('Nenhum perfil encontrado.'), nl
        ;   listar_perfis(Perfis, 1),
            nl,
            write('Digite o número do perfil que deseja carregar: '), nl,
            read_line_to_string(user_input, EscolhaStr),
            (   number_string(Indice, EscolhaStr),
                nth1(Indice, Perfis, NomeArquivo)
            ->  atom_concat('../profiles/', NomeArquivo, CaminhoCompleto),
                
                % Limpa os dados e o perfil ativo anterior da memória RAM
                retractall(assistiu(_, _)),
                retractall(caminho_perfil_ativo(_)),
                retractall(perfil_ativo(_)),
                
                % Carrega os fatos do arquivo escolhido
                consult(CaminhoCompleto),
                
                
                % Extrai o nome do perfil (removendo a extensão .pl) e define como ativo
                file_name_extension(NomePerfil, '.pl', NomeArquivo),
                assertz(perfil_ativo(NomePerfil)),
                
                format('Perfil "~w" carregado com sucesso!~n', [NomePerfil]),
                salvar_perfil_ativo(CaminhoCompleto)
            ;   write('Opção inválida.'), nl
            )
        )
    ;   write('Diretório de perfis não encontrado.'), nl
    ),
    !,
    nl.
*/

% Opção 2: Carregar perfil
tratar_opcao(2) :-
    write('-------- CARREGAR PERFIL --------'), nl,
    (   exists_directory('../profiles')
    ->  directory_files('../profiles', TodosArquivos),
        include(eh_arquivo_pl, TodosArquivos, Perfis),
        (   Perfis == []
        ->  write('Nenhum perfil encontrado.'), nl
        ;   listar_perfis(Perfis, 1),
            nl,
            write('Digite o número do perfil que deseja carregar: '), nl,
            read_line_to_string(user_input, EscolhaStr),
            (   number_string(Indice, EscolhaStr),
                nth1(Indice, Perfis, NomeArquivo)
            ->  atom_concat('../profiles/', NomeArquivo, CaminhoCompleto),

                % Limpa os dados e o perfil ativo anterior da memória RAM
                retractall(assistiu(_, _)),
                retractall(perfil_ativo(_)),
                retractall(caminho_perfil_ativo(_)),

                % Carrega os fatos do arquivo escolhido para a RAM
                consult(CaminhoCompleto),

                file_name_extension(NomePerfil, '.pl', NomeArquivo),
                assertz(perfil_ativo(NomePerfil)),
                assertz(caminho_perfil_ativo(CaminhoCompleto)),

                format('Perfil "~w" carregado com sucesso!~n', [NomePerfil])
            ;   write('Opção inválida.'), nl
            )
        )
    ;   write('Diretório de perfis não encontrado.'), nl
    ).

% Auxiliares necessários
eh_arquivo_pl(Arquivo) :-
    atom_concat(_, '.pl', Arquivo).

listar_perfis([], _).
listar_perfis([H|T], N) :-
    format('[~w] ~w~n', [N, H]),
    N1 is N + 1,
    listar_perfis(T, N1).


% Opção 3: Excluir perfil
tratar_opcao(3):- 
    write('Qual perfil você gostaria de exluir?'), nl,
    read_line_to_string(user_input, NomeString),
    atom_string(NomeAtom, NomeString),
    
    % Encontra o caminho para o arquivo do perfil
    atom_concat(NomeAtom, '.pl', NomeArquivo),
    atom_concat('../profiles/', NomeArquivo, DirArquivo),

    % Verifica se o perfil existe
    (
        exists_file(DirArquivo) -> delete_file(DirArquivo),
        format('Perfil "~w" apagado com sucesso! ~n', [NomeAtom]) ;
        format('Aviso: O perfil "~w" não foi encontrado. ~n', [NomeAtom]) 
    )
.

% Opção 4: Meus animes
    % Lista os animes assistidos pelo usuário

tratar_opcao(4):-
    findall(Titulo, assistiu(Titulo, _Avaliacao), Animes),
    write(Animes), nl
.

salvar_anime(Titulo, Avaliacao) :-
    (   perfil_ativo(_)
    ->  assertz(assistiu(Titulo, Avaliacao)),
        write('Anime registrado (será salvo ao sair).'), nl
    ;   write('Erro: crie ou carregue um perfil antes de adicionar animes.'), nl
    ).

% Opção 5: Adicionar anime assitido
tratar_opcao(5):-
    % Lê o título do anime que o usuário deseja adicionar ao seu perfil
    write('Qual o título do anime: '),
    read_line_to_string(user_input, Titulo),
    % atom_string(NomeAnime, String),

    /*
    -> Ao fazer a integração com a API do Anilist, o sistema deve primeiramente
    buscar o nome desse anime na base de dados para garantir que o usuário não inseriu
    um anime inválido ou que ele escreveu o título errado
        1. Se o anime for válido, prossegue para a avaliação
        2. Se o anime for inválido, avisa para o usuário e pergunta se ele quer inserir outro anime ou verificar se escreveu corretamente
    */

    % Pergunta qual é a sua opinião sobre ele, o que é importante para decidir o peso que as características desse anime terão na recomendação de outros animes ao usuário
    write('O que você achou desse anime? Você amou, gostou, não gostou ou odiou?'),
    read_line_to_string(user_input, Avaliacao),
    % atom_string(PesoAtom, String),

    % Armazena o anime no arquivo do perfil como um fato
    salvar_anime(Titulo, Avaliacao)
.

% Opção 6: Sugestão de anime
tratar_opcao(6) :-
    (   \+ perfil_ativo(_)
    ->  write('Erro: crie ou carregue um perfil antes de pedir recomendação.'), nl
    ;   findall(assistiu(T, Tipo), assistiu(T, Tipo), Assistidos),
        (   Assistidos == []
        ->  write('Você ainda não avaliou nenhum anime neste perfil para gerar recomendação.'), nl
        ;   write('Analisando seus animes assistidos e calculando médias de gêneros e tags...'), nl,
            coletar_itens_ponderados(Assistidos, ItensPonderados),
            (   ItensPonderados == []
            ->  write('Não foi possível obter gêneros/tags dos animes assistidos na API.'), nl
                ;   calcular_medias_itens(ItensPonderados, Medias),
                melhores_filtros(Medias, Filtros),
                exibir_filtros(Filtros),
                buscar_candidatos_multiplos(Filtros, Candidatos),
                pontuar_candidatos(Candidatos, Medias, Assistidos, Pontuados),
                pegar_top_n(Pontuados, 5, Top5),
                exibir_recomendacoes(Top5)
            )
        )
    ).

% Opção 7: Sugestão aleatória
tratar_opcao(7) :-
    (   \+ perfil_ativo(_)
    -> write('Erro: Crie ou carregue um perfil antes de pedir uma sugestão.'),
nl
    ;   garantir_catalogo
    -> sugestao_aleatoria
    ;   write('Não foi possível carregar o catálogo.'), nl
    ).

sugestao_aleatoria :-

    % Normaliza os títulos já assistidos para o mesmo formato de título_chave/2
    findall(Chave,
        (   assistiu(T, _),
            normalizar_titulo(T, Chave)
        ),
        ChavesAssistidas),

    % Coleta os IDs do catálogo cujjo o título não está na lista acima
    findall(Id,
        (   anime(Id, _, _, _),
            \+ ( titulo_chave(Id, C), memberchk(C, ChavesAssistidas) )
        ),
        Elegiveis),

    % Sorteia e exibe
    (   Elegiveis == []
    ->  write('Não há animes não assistidos disponíveis para sorteio.'), nl
    ;   length(Elegiveis, Len),
        random_between(1, Len, Idx),
        nth1(Idx, Elegiveis, IdSorteado),
        anime(IdSorteado, Titulo, Gen, Ano),
        nl, write('-------- RECOMENDADOS --------'), nl,
        format('  Título: ~w~n', [Titulo]),
        (   integer(Ano), Ano > 0 -> format('  Ano: ~w~n', [Ano]) ; true ),
        (   Gen \= desconhecido   -> format('  Gênero: ~w~n', [Gen]) ; true ),
        (   popularidade_externa(IdSorteado, Pop), integer(Pop)
        ->  format('  Popularidade AniList: ~D~n', [Pop])
        ;   true
        )
    ).

% Mesma normalização usada por chave_titulo/2 (para casar títulos do usuário com titulo_chave/2)
normalizar_titulo(Titulo, Chave) :-
    (   atom(Titulo) -> atom_string(Titulo, S) ; S = Titulo ),
    string_lower(S, Min),
    normalize_space(string(Chave), Min).

% Consulta Anilist
consulta_catalogo("
% Consulta GraphQL, que pede animes com id, titulo, genero e ano específico de acordo com cada página, e é ordenado por ID

    query ($page: Int, $perPage: Int){
        Page(page: $page, perPage: $perPage){
            pageInfo {hasNextPage}
            media(type: ANIME, sort: POPULARITY_DESC){
                id
                title { romaji english }
                genres
                seasonYear
                popularity
            }
        }
    }
").

buscar_pagina(Pagina, Page) :-                                                          % Define o predicado que busca uma página 
    consulta_catalogo(Q),
    Corpo = _{query: Q, variables: _{page: Pagina, perPage: 5}},                           % Define o corpo da requisição, a consulta (query) e os valores das variáveis (página pedida e 10 itens por página)
    http_post('https://graphql.anilist.co', json(Corpo), Resp, [json_object(dict)]),    % Envia POST para a API, transformando Corpo em JSON, em resposta se tem em Resp, e logo depois se converte o JSON em dicionário Prolog
    Page = Resp.data.'Page'.                                                            % Extrai da resposta data -> page

carregar_catalogo(Max) :- carregar(1, Max).                                            % Começa na pag 1 e vai até Max

carregar_api(MaxPaginas) :-
    retractall(anime(_, _, _, _)),
    retractall(genero(_, _)),
    retractall(popularidade_externa(_, _)),
    retractall(titulo_chave(_, _)),
    carregar(1, MaxPaginas).

carregar(P, Max) :-
    P =< Max, !,
    buscar_pagina(P, Page),
    forall(member(M, Page.media), salvar_anime_api(M)),
    ( Page.pageInfo.hasNextPage == true
    -> sleep(1), P1 is P + 1, carregar(P1, Max)
    ; true).
carregar(_, _).

guardar_anime_api(M) :-
    Id = M.id,
    Tit = M.title,
    Generos = M.genres,
    ( string(Tit.english) -> T = Tit.english ; T = Tit.romaji ),
    ( integer(M.seasonYear) -> Ano = M.seasonYear ; Ano = 0 ),
    ( integer(M.popularity) -> Pop = M.popularity ; Pop = 0 ),
    (   Generos = [G|_]
    ->  string_lower(G, GL), atom_string(Gen, GL)
    ;   Gen = desconhecido ),
    assertz(anime(Id, T, Gen, Ano)),
    assertz(popularidade_externa(Id, Pop)),
    forall(member(G2, Generos),
            ( string_lower(G2, L), atom_string(A, L),
            assertz(genero(Id, A)) )),
    % chaves para casar com os títulos digitados pelos usuários
    forall(( member(Campo, [english, romaji]),
            get_dict(Campo, Tit, Nome), string(Nome) ),
            ( chave_titulo(Nome, Chave),
            assertz(titulo_chave(Id, Chave)) )).

chave_titulo(Texto, Chave) :-
    string_lower(Texto, Min),
    normalize_space(string(Chave), Min).

garantir_catalogo :-
    (   catalogo_carregado
        -> true
    ;   catch(carregar_api(2), _, fail),
        assertz(catalogo_carregado)
    ).

% Notas de todos os usuários para esse anime (casando pelos dois títulos)
avaliacoes(Id, Notas) :-
    findall(C, titulo_chave(Id, C), Cs0),
    sort(Cs0, Cs),                      % evita contar duas vezes se os títulos forem iguais
    findall(N, (member(C, Cs), avaliacao(_, C, N) ), Notas).    

media_anime(Id, Media, Q) :-
    avaliacoes(Id, Notas),
    Notas \= [],
    sum_list(Notas, S),
    length(Notas, Q),
    Media is S/Q.
    
primeiros(K, Lista, Top) :-
    length(Lista, Tam),
    N is min(K, Tam),
    length(Top, N),
    append(Top, _, Lista).

ranking_sistema(K, Top) :-
    minimo_avaliacoes(Min),
    findall(M-Q-Id,
            ( anime(Id, _, _, _),
            media_anime(Id, M, Q),
            Q >= Min ),
            Pares),
    sort(0, @>=, Pares, Ordenados),
    primeiros(K, Ordenados, Top).

ranking_anilist(K, Excluir, Top) :- 
% Lista 2: mais populares na AniList, sem repetir os da lista 1 (Pop-Id)
    
    findall(Pop-Id,
            ( popularidade_externa(Id, Pop),
            \+ memberchk(Id, Excluir) ),
            Pares),
    sort(0, @>=, Pares, Ordenados),
    primeiros(K, Ordenados, Top).


% Opção 8: Sugerir animes populares
tratar_opcao(8):-       
write('----- ANIMES POPULARES -----'), nl,
    (   garantir_catalogo
    ->  carregar_avaliacoes_do_sistema,
        ranking_sistema(5, TopSis),
        findall(Id, member(_-_-Id, TopSis), Ids),
        ranking_anilist(10, Ids, TopApi),
        nl, write('>> Mais bem avaliados pelos usuários do sistema:'), nl,
        exibir_sistema(TopSis),
        nl, write('>> Mais populares na AniList:'), nl,
        exibir_api(TopApi, 1)
    ;   write('Não foi possível acessar a AniList. Verifique sua conexão.'), nl
    ).

    exibir_sistema([]) :- !,
        write('Ainda não há avaliações suficientes dos usuários.'), nl.
    exibir_sistema(Top) :- exibir_sis(Top, 1).

    exibir_sis([], _).
    exibir_sis([M-Q-Id|Resto], N) :-
        anime(Id, T, _, _),
        format('[~w] ~w  (média ~1f, ~w avaliações)~n', [N, T, M, Q]),
        N1 is N + 1,
        exibir_sis(Resto, N1).

    exibir_api([], _).
    exibir_api([Pop-Id|Resto], N) :-
        anime(Id, T, _, _),
        format('[~w] ~w  (~D usuários na AniList)~n', [N, T, Pop]),
        N1 is N + 1,
        exibir_api(Resto, N1).

% Descobre estação e ano correntes (hemisfério norte, padrão AniList)
season_atual(Estacao, Ano) :-
    get_time(TS),
    stamp_date_time(TS, date(Ano, Mes, _, _, _, _, _, _, _), local),
    (   Mes =< 3  -> Estacao = "WINTER"
    ;   Mes =< 6  -> Estacao = "SPRING"
    ;   Mes =< 9  -> Estacao = "SUMMER"
    ;   Estacao = "FALL"
    ).

% Opção 9: Sugerir animes da season atual
tratar_opcao(9) :-
    write('----- ANIMES DA SEASON ATUAL -----'), nl,
    season_atual(Estacao, Ano),
    format('Consultando ~w ~w no AniList...~n', [Estacao, Ano]),
    (   buscar_animes_season(Estacao, Ano, Candidatos),
        Candidatos \= []
    ->  nl,
        write('>> Em exibição / recém-lançados nesta temporada (ordem: popularidade):'), nl,
        exibir_season(Candidatos, 1)
    ;   write('Não foi possível obter animes da season atual (rede ou API).'), nl
    ).

buscar_animes_season(Estacao, Ano, Candidatos) :-
    Query = "
        query ($season: MediaSeason, $seasonYear: Int, $perPage: Int) {
            Page(perPage: $perPage) {
                media(type: ANIME, season: $season, seasonYear: $seasonYear,
                    sort: POPULARITY_DESC) {
                    title { romaji english }
                    genres
                    episodes
                    popularity
                }
            }
        }
    ",
    Vars  = _{season: Estacao, seasonYear: Ano, perPage: 20},
    Corpo = _{query: Query, variables: Vars},
    catch(
        (   http_post('https://graphql.anilist.co', json(Corpo), Resp,
                    [json_object(dict)]),
            get_dict(data, Resp, Data),
            Data \= null,
            get_dict('Page', Data, Page),
            Page \= null,
            get_dict(media, Page, MediaList),
            is_list(MediaList),
            findall(
                season_item(Titulo, Generos, Eps, Pop),
                (   member(M, MediaList),
                    is_dict(M),
                    titulo_do_dict(M, Titulo),
                    (   get_dict(genres, M, GL), is_list(GL) -> Generos = GL ; Generos = [] ),
                    (   get_dict(episodes, M, E), integer(E) -> Eps = E ; Eps = 0 ),
                    (   get_dict(popularity, M, P), integer(P) -> Pop = P ; Pop = 0 )
                ),
                Candidatos
            )
        ),
        Erro,
        (   format('Erro ao consultar AniList: ~w~n', [Erro]),
            fail
        )
    ).

% Extrai título em inglês (preferido) ou romaji
titulo_do_dict(M, Titulo) :-
    get_dict(title, M, T),
    (   get_dict(english, T, En), string(En), En \= ""
    ->  Titulo = En
    ;   get_dict(romaji, T, Ro), string(Ro)
    ->  Titulo = Ro
    ).

exibir_season([], _).
exibir_season([season_item(Titulo, Generos, Eps, Pop)|Resto], N) :-
    (   Generos = [G1, G2|_] -> atomic_list_concat([G1, ', ', G2], GStr)
    ;   Generos = [G1]       -> GStr = G1
    ;                          GStr = '-'
    ),
    (   Eps > 0
    ->  format('  [~w] ~w  (~w eps | ~w | pop ~D)~n', [N, Titulo, Eps, GStr, Pop])
    ;   format('  [~w] ~w  (~w | pop ~D)~n', [N, Titulo, GStr, Pop])
    ),
    N1 is N + 1,
    exibir_season(Resto, N1).

% Opção 10: Sugerir animes da próxima season

% Não precisar digitar "iniciar" toda vez que abrir menu
:- initialization(iniciar).