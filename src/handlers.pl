:- use_module(library(http/http_json)).
:- use_module(library(http/http_client)).

:- dynamic avaliacao/2.
:- dynamic perfil_ativo/1.
:- dynamic caminho_perfil_ativo/1.
:- dynamic assistiu/2.
:- dynamic anime/4, genero/2. 
:- discontiguous tratar_opcao/1.
:- dynamic popularidade_externa/2.
:- dynamic titulo_chave/2.
:- dynamic catalogo_carregado/0.

minimo_avaliacoes(2).  

/*
-----------------------------------------------------------------------------------
Avaliação
-----------------------------------------------------------------------------------
*/
avaliacao(amou, 2).
avaliacao(gostou, 1).
avaliacao(nao_gostou, -1).
avaliacao(odiou, -2).


mapear_escolha(1, amou).
mapear_escolha(2, gostou).
mapear_escolha(3, nao_gostou).
mapear_escolha(4, odiou).

rotulo_avaliacao(amou, 'Amou').
rotulo_avaliacao(gostou, 'Gostou').
rotulo_avaliacao(nao_gostou, 'Não gostou').
rotulo_avaliacao(odiou, 'Odiou').
rotulo_avaliacao(Tipo, Tipo).

% -----------------------------------------------------------------------------------
% Predicados auxiliares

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
                assistiu(Titulo, Tipo),
                format(Stream, 'assistiu(~q, ~q).~n', [Titulo, Tipo])
            ),
            close(Stream)
        ),
        format('Dados salvos em "~w".~n', [CaminhoArquivo])
    ;   write('Nenhum perfil ativo para salvar no disco.'), nl
    ).

ler_avaliacao(Tipo) :-
    repeat,
    nl,
    write('O que você achou desse anime?'), nl,
    write('[1] Amou'), nl,
    write('[2] Gostou'), nl,
    write('[3] Não gostou'), nl,
    write('[4] Odiou'), nl,
    read_line_to_string(user_input, EscolhaStr),
    (   number_string(Escolha, EscolhaStr),
        mapear_escolha(Escolha, Tipo)
    ->  !
    ;   write('Opção inválida. Digite um número de 1 a 4.'), nl,
        fail
    ).

peso_anime_assistido(Titulo, Peso) :-
    assistiu(Titulo, Tipo),
    avaliacao(Tipo, Peso).

buscar_animes_anilist(TituloBusca, ListaTitulos) :-
    Query = "
        query ($search: String, $perPage: Int) {
            Page(perPage: $perPage) {
                media(search: $search, type: ANIME) {
                    id
                    title {
                        romaji
                        english
                    }
                }
            }
        }
    ",
    Corpo = _{query: Query, variables: _{search: TituloBusca, perPage: 10}},
    catch(
        (
            http_post(
                'https://graphql.anilist.co',
                json(Corpo),
                Resp,
                [json_object(dict)]
            ),
            MediaList = Resp.data.'Page'.media,
            is_list(MediaList),
            findall(
                Titulo,
                (
                    member(M, MediaList),
                    M \= null,
                    extrair_titulo_media(M, Titulo)
                ),
                TitulosBrutos
            ),
            list_to_set(TitulosBrutos, ListaTitulos),
            ListaTitulos \= []
        ),
        _Erro,
        fail
    ).

extrair_titulo_media(Media, Titulo) :-
    Romaji = Media.title.romaji,
    (   string(Romaji), Romaji \= ""
    ->  Titulo = Romaji
    ;   English = Media.title.english,
        string(English), English \= ""
    ->  Titulo = English
    ).

exibir_opcoes_animes([], _).
exibir_opcoes_animes([H|T], N) :-
    format('[~w] ~w~n', [N, H]),
    N1 is N + 1,
    exibir_opcoes_animes(T, N1).

escolher_anime(Titulos, TituloEscolhido) :-
    nl,
    write('Animes encontrados:'), nl,
    exibir_opcoes_animes(Titulos, 1),
    write('[0] Cancelar'), nl,
    write('Escolha o número do anime: '), nl,
    read_line_to_string(user_input, EscolhaStr),
    number_string(Indice, EscolhaStr),
    (   Indice =:= 0
    ->  fail
    ;   nth1(Indice, Titulos, TituloEscolhido)
    ).

coletar_itens_ponderados([], []).
coletar_itens_ponderados([assistiu(Titulo, Tipo)|Resto], TodosItens) :-
    normalizar_busca_anilist(Titulo, QuerySearch),
    (   avaliacao(Tipo, Peso),
        buscar_detalhes_anime_anilist(Titulo, Generos, Tags)
    ->  take_n(2, Generos, Generos2),
        take_n(5, Tags, Tags5),
        findall(
            item_peso(genero(G), Peso),
            member(G, Generos2),
            ListaG
        ),
        findall(
            item_peso(tag(T), Peso),
            member(T, Tags5),
            ListaT
        ),
        append(ListaG, ListaT, ItensAtual)
    ;   format('Falha ao buscar detalhes: original="~w" | busca="~w"~n', [Titulo, QuerySearch]),
        ItensAtual = []
    ),
    coletar_itens_ponderados(Resto, ItensResto),
    append(ItensAtual, ItensResto, TodosItens).

normalizar_busca_anilist(TituloOriginal, TituloLimpo) :-
    (   atom(TituloOriginal) -> atom_string(TituloOriginal, TituloStr) ; TituloStr = TituloOriginal ),
    (   sub_string(TituloStr, Before, _, _, "(")
    ->  sub_string(TituloStr, 0, Before, _, ParteAntes),
        normalize_space(string(TituloLimpo), ParteAntes)
    ;   normalize_space(string(TituloLimpo), TituloStr)
    ).

buscar_detalhes_anime_anilist(TituloBusca, Generos, Tags) :-
    normalizar_busca_anilist(TituloBusca, QuerySearch),
    Query = "query ($search: String) { Page(perPage: 1) { media(search: $search, type: ANIME) { genres tags { name } } } }",
    Corpo = _{query: Query, variables: _{search: QuerySearch}},
    sleep(0.5),
    catch(
        (
            http_post(
                'https://graphql.anilist.co',
                json(Corpo),
                Resp,
                [json_object(dict)]
            ),
            get_dict(data, Resp, Data),
            Data \= null,
            get_dict('Page', Data, Page),
            Page \= null,
            get_dict(media, Page, MediaList),
            MediaList = [Media|_],
            Media \= null,
            (   get_dict(genres, Media, GList), is_list(GList) -> Generos = GList ; Generos = [] ),
            (   get_dict(tags, Media, TList), is_list(TList)
            ->  findall(NomeTag, (member(ObjTag, TList), is_dict(ObjTag), get_dict(name, ObjTag, NomeTag)), Tags)
            ;   Tags = []
            )
        ),
        Erro,
        (
            format('Erro na API para "~w": ~w~n', [QuerySearch, Erro]),
            fail
        )
    ).

calcular_medias_itens(ItensPonderados, Medias) :-
    findall(Item, member(item_peso(Item, _), ItensPonderados), ItensBrutos),
    list_to_set(ItensBrutos, ItensUnicos),
    findall(
        media_item(Item, Media),
        (
            member(Item, ItensUnicos),
            findall(Peso, member(item_peso(Item, Peso), ItensPonderados), Pesos),
            Pesos \= [],
            sum_list(Pesos, Soma),
            length(Pesos, Qtd),
            Media is Soma / Qtd
        ),
        Medias
    ).

melhor_filtro_candidatos(Medias, TipoFiltro, ValorFiltro) :-
    findall(
        Media-Item,
        (
            member(media_item(Item, Media), Medias),
            Media > 0
        ),
        Positivos
    ),
    Positivos \= [],
    sort(1, @>=, Positivos, [MelhorMedia-MelhorItem|_]),
    !,
    (   MelhorItem = genero(G)
    ->  TipoFiltro = genero, ValorFiltro = G
    ;   MelhorItem = tag(T)
    ->  TipoFiltro = tag, ValorFiltro = T
    ),
    format('Maior afinidade encontrada: ~w "~w" (média ~2f).~n', [TipoFiltro, ValorFiltro, MelhorMedia]).

melhor_filtro_candidatos(_, popular, '').

% Escolhe os 3 melhores gêneros e as 5 melhores tags (só os de média positiva)
melhores_filtros(Medias, Filtros) :-
    findall(M-genero(G), (member(media_item(genero(G), M), Medias), M > 0), Gs0),
    sort(1, @>=, Gs0, Gs),
    pegar_top_n(Gs, 3, TopG),
    findall(M-tag(T), (member(media_item(tag(T), M), Medias), M > 0), Ts0),
    sort(1, @>=, Ts0, Ts),
    pegar_top_n(Ts, 5, TopT),
    append(TopG, TopT, Filtros).

% Busca candidatos para cada filtro e junta tudo numa lista só
buscar_candidatos_multiplos([], Candidatos) :-
    !,
    buscar_candidatos_por_filtro(popular, _, Candidatos).
buscar_candidatos_multiplos(Filtros, Candidatos) :-
    findall(
        Cands,
        (   member(_-Item, Filtros),
            filtro_do_item(Item, Tipo, Valor),
            sleep(1),
            buscar_candidatos_por_filtro(Tipo, Valor, Cands)
        ),
        Listas
    ),
    append(Listas, Candidatos).

filtro_do_item(genero(G), genero, G).
filtro_do_item(tag(T), tag, T).

exibir_filtros(Filtros) :-
    write('Gêneros e tags com maior afinidade:'), nl,
    forall(member(M-Item, Filtros),
           format('  ~w (média ~2f)~n', [Item, M])).

buscar_candidatos_por_filtro(genero, Genero, Candidatos) :-
    Query = "
        query ($genre: String, $perPage: Int) {
            Page(perPage: $perPage) {
                media(type: ANIME, genre: $genre, sort: POPULARITY_DESC) {
                    title {
                        romaji
                        english
                    }
                    genres
                    tags {
                        name
                    }
                }
            }
        }
    ",
    Vars = _{genre: Genero, perPage: 25},
    executar_busca_candidatos(Query, Vars, Candidatos).

buscar_candidatos_por_filtro(tag, Tag, Candidatos) :-
    Query = "
        query ($tag: String, $perPage: Int) {
            Page(perPage: $perPage) {
                media(type: ANIME, tag: $tag, sort: POPULARITY_DESC) {
                    title {
                        romaji
                        english
                    }
                    genres
                    tags {
                        name
                    }
                }
            }
        }
    ",
    Vars = _{tag: Tag, perPage: 25},
    executar_busca_candidatos(Query, Vars, Candidatos).

buscar_candidatos_por_filtro(popular, _, Candidatos) :-
    Query = "
        query ($perPage: Int) {
            Page(perPage: $perPage) {
                media(type: ANIME, sort: POPULARITY_DESC) {
                    title {
                        romaji
                        english
                    }
                    genres
                    tags {
                        name
                    }
                }
            }
        }
    ",
    Vars = _{perPage: 25},
    executar_busca_candidatos(Query, Vars, Candidatos).

executar_busca_candidatos(Query, Vars, Candidatos) :-
    Corpo = _{query: Query, variables: Vars},
    catch(
        (   http_post('https://graphql.anilist.co', json(Corpo), Resp,
                      [json_object(dict)]),
            get_dict(data, Resp, Data),
            get_dict('Page', Data, Page),
            get_dict(media, Page, MediaList),
            findall(
                cand(Titulo, Generos2, Tags5),
                (   member(M, MediaList),
                    is_dict(M),
                    extrair_titulo_media(M, Titulo),
                    (   get_dict(genres, M, GL), is_list(GL) -> Generos = GL ; Generos = [] ),
                    (   get_dict(tags, M, TL), is_list(TL)
                    ->  findall(N, (member(O, TL), is_dict(O), get_dict(name, O, N)), Tags)
                    ;   Tags = []
                    ),
                    take_n(2, Generos, Generos2),
                    take_n(5, Tags, Tags5)
                ),
                Candidatos
            )
        ),
        Erro,
        (   format('Erro ao buscar candidatos: ~w~n', [Erro]),
            Candidatos = []
        )
    ).

pontuar_candidatos(Candidatos, Medias, Assistidos, Pontuados) :-
    findall(
        Score-Titulo,
        (
            member(cand(Titulo, Generos2, Tags5), Candidatos),
            \+ member(assistiu(Titulo, _), Assistidos),
            findall(
                ValG,
                (member(G, Generos2), member(media_item(genero(G), ValG), Medias)),
                ValsG
            ),
            findall(
                ValT,
                (member(T, Tags5), member(media_item(tag(T), ValT), Medias)),
                ValsT
            ),
            append(ValsG, ValsT, TodosVals),
            sum_list(TodosVals, Score)
        ),
        PontuadosBrutos
    ),
    agrupar_melhor_score_por_titulo(PontuadosBrutos, Pontuados).

agrupar_melhor_score_por_titulo(Brutos, Pontuados) :-
    sort(1, @>=, Brutos, Ordenados),
    dedup_por_titulo(Ordenados, [], Pontuados).

dedup_por_titulo([], _, []).
dedup_por_titulo([Score-Titulo|Resto], Vistos, Saida) :-
    (   memberchk(Titulo, Vistos)
    ->  dedup_por_titulo(Resto, Vistos, Saida)
    ;   Saida = [Score-Titulo|SaidaResto],
        dedup_por_titulo(Resto, [Titulo|Vistos], SaidaResto)
    ).

take_n(0, _, []) :- !.
take_n(_, [], []) :- !.
take_n(N, [H|T], [H|R]) :-
    N > 0,
    N1 is N - 1,
    take_n(N1, T, R).

pegar_top_n([], _, []) :- !.
pegar_top_n(_, 0, []) :- !.
pegar_top_n([H|T], N, [H|R]) :-
    N > 0,
    N1 is N - 1,
    pegar_top_n(T, N1, R).

exibir_recomendacoes([]) :-
    !,
    write('Nenhuma recomendação encontrada no momento.'), nl.
exibir_recomendacoes(Top5) :-
    nl,
    write('-------- TOP 5 RECOMENDAÇÕES --------'), nl,
    exibir_lista_top5(Top5, 1).

exibir_lista_top5([], _).
exibir_lista_top5([Score-Titulo|Resto], Indice) :-
    format('  [~w] ~w (pontuação: ~2f)~n', [Indice, Titulo, Score]),
    ProximoIndice is Indice + 1,
    exibir_lista_top5(Resto, ProximoIndice).

debug_detalhes(Titulo) :-
    Query = "query ($search: String) { Page(perPage: 1) { media(search: $search, type: ANIME) { id title { romaji } genres tags { name } } } }",
    Corpo = _{query: Query, variables: _{search: Titulo}},
    catch(
        http_post('https://graphql.anilist.co', json(Corpo), Resp,
                  [json_object(dict), status_code(Code)]),
        E,
        ( print_message(error, E), fail )
    ),
    format('HTTP ~w~n', [Code]),
    print(Resp), nl.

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
tratar_opcao(4) :-
    (   perfil_ativo(NomePerfil)
    ->  format('~n-------- ANIMES ASSISTIDOS (~w) --------~n', [NomePerfil]),
        findall(
            anime_assistido(Titulo, Tipo),
            assistiu(Titulo, Tipo),
            ListaAnimes
        ),
        (   ListaAnimes == []
        ->  write('Nenhum anime registrado neste perfil ainda.'), nl
        ;   exibir_animes_assistidos(ListaAnimes, 1)
        )
    ;   write('Erro: crie ou carregue um perfil antes de visualizar seus animes.'), nl
    ).

salvar_anime(Titulo, Tipo) :-
    (   \+ perfil_ativo(_)
    ->  write('Erro: crie ou carregue um perfil antes de adicionar animes.'), nl
    ;   assistiu(Titulo, _)
    ->  format('O anime "~w" já está registrado no seu perfil.~n', [Titulo])
    ;   assertz(assistiu(Titulo, Tipo)),
        format('Anime "~w" registrado como "~w" na memória (será salvo ao sair).~n', [Titulo, Tipo])
    ).

exibir_animes_assistidos([], _).
exibir_animes_assistidos([anime_assistido(Titulo, Tipo)|Resto], Indice) :-
    rotulo_avaliacao(Tipo, Rotulo), !,
    format('  [~w] ~w — Avaliação: ~w~n', [Indice, Titulo, Rotulo]),
    ProximoIndice is Indice + 1,
    exibir_animes_assistidos(Resto, ProximoIndice).

% Opção 5: Adicionar anime assitido
tratar_opcao(5) :-
    (   perfil_ativo(_)
    ->  write('Qual o título do anime: '), nl,
        read_line_to_string(user_input, TituloEntrada),
        (   TituloEntrada == ""
        ->  write('O título não pode estar vazio.'), nl
        ;   write('Buscando animes no AniList...'), nl,
            (   buscar_animes_anilist(TituloEntrada, Titulos)
            ->  (   escolher_anime(Titulos, TituloOficial)
                ->  format('Selecionado: ~w~n', [TituloOficial]),
                    ler_avaliacao(Tipo),
                    salvar_anime(TituloOficial, Tipo)
                ;   write('Operação cancelada ou opção inválida.'), nl
                )
            ;   write('Anime não encontrado na base de dados do AniList ou houve erro de digitação.'), nl,
                write('Verifique a grafia do título e tente novamente.'), nl
            )
        )
    ;   write('Erro: crie ou carregue um perfil antes de adicionar animes.'), nl
    ).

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
