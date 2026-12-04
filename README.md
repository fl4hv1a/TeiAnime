# TeiAnime

Sistema de recomendação de animes em Prolog, desenvolvido para a disciplina de **Lógica para Ciência da Computação**.

## 1. Objetivo do sistema

Recomendar diferentes tipos de animes aos usuários, com funcionalidades como avaliação e registro de animes assistidos. Tudo fica salvo no perfil de cada usuário.

## 2. Regras

### 2.1 Base de conhecimento

- `avaliacao(Tipo, Peso)`: converte a opinião do usuário em um valor numérico. Amou vale 2, gostou vale 1, nao_gostou vale -1 e odiou vale -2.
- `assistiu(Titulo, Tipo)`: fato dinâmico que guarda cada anime assistido e a avaliação dada a ele. Forma o perfil do usuário.
- `perfil_ativo(Nome)`: fato dinâmico que indica qual perfil está carregado no momento.
- `caminho_perfil_ativo(Caminho)`: fato dinâmico que indica em qual arquivo o perfil ativo será salvo ao sair.
- `mapear_escolha(N, Tipo)`: traduz a opção digitada pelo usuário (de 1 a 4) para a avaliação correspondente.
- `rotulo_avaliacao(Tipo, Texto)`: traduz a avaliação para o texto exibido na tela, como "Amou" ou "Não gostou".

### 2.2 Regras de recomendação

O sistema transforma as avaliações do usuário em pesos, calcula a afinidade média dele com cada gênero e tag, busca animes populares nesses critérios e os ordena pela soma das afinidades, excluindo os que ele já assistiu. O TeiAnime funciona como um conjunto de regras encadeadas, em que a saída de uma é a entrada da seguinte.

1. `coletar_itens_ponderados/2`: percorre os animes assistidos e, para cada um, consulta o AniList para obter gêneros e tags. Mantém os 2 primeiros gêneros e as 5 primeiras tags e gera fatos no formato `item_peso(genero("Drama"), 2)`, em que o peso vem da avaliação do usuário. Um anime amado gera itens com peso 2, e um anime odiado gera itens com peso -2.
2. `buscar_detalhes_anime_anilist/3` e `normalizar_busca_anilist/2`: a primeira envia uma consulta GraphQL à API do AniList e devolve a lista de gêneros e tags do anime. A segunda limpa o título antes da busca, removendo trechos entre parênteses, como "(2011)", que atrapalham a pesquisa.
3. `calcular_medias_itens/2`: agrupa os itens iguais e calcula a média dos pesos de cada gênero e tag. Por exemplo, se o gênero Drama aparece em três animes avaliados com pesos 2, 2 e -1, a afinidade com Drama é 1,0. Esse valor representa o gosto do usuário por aquele gênero ou tag.
4. `melhores_filtros/2`: seleciona os 3 gêneros e as 5 tags com maior média, considerando apenas os de média positiva. Esses são os critérios usados para procurar novos animes.
5. `buscar_candidatos_multiplos/2` e `buscar_candidatos_por_filtro/3`: para cada gênero ou tag selecionado, consultam o AniList e trazem os 25 animes mais populares daquele critério, unindo as listas em uma só. Se o usuário não tiver nenhum critério positivo, o sistema usa os animes mais populares em geral.
6. `pontuar_candidatos/4`: atribui uma pontuação a cada candidato. Primeiro descarta os animes que o usuário já assistiu. Depois soma as médias de afinidade dos gêneros e tags do candidato que também aparecem no perfil. Por exemplo, um anime com o gênero Drama (média 2,0), o gênero Music (média 2,0) e uma tag com média 1,5 recebe pontuação 5,5.
7. `agrupar_melhor_score_por_titulo/2` e `dedup_por_titulo/3`: como o mesmo anime pode aparecer em mais de um filtro, ordenam a lista do maior para o menor score e mantêm apenas a primeira ocorrência de cada título, que é a de maior pontuação.
8. `pegar_top_n/3` e `exibir_recomendacoes/1`: selecionam os 5 melhores animes da lista ordenada e os exibem na tela.

### 2.3 Regras de gerenciamento de perfil

- `criar_perfil/1`: limpa a memória e ativa um novo perfil, que fica apenas na memória até ser salvo.
- `tratar_opcao(2)`: lista os arquivos da pasta de perfis, limpa os fatos anteriores e usa `consult/1` para carregar os fatos `assistiu/2` do perfil escolhido.
- `salvar_anime/2`: verifica se há um perfil ativo e se o anime já foi registrado, e só então adiciona o fato com `assertz`.
- `salvar_perfil_em_disco/0`: grava, ao sair, todos os fatos `assistiu/2` no arquivo do perfil, que é, portanto, um programa Prolog legível.
- `tratar_opcao/1`: predicado para criação de perfil. Pede que o usuário escreva o nome do perfil e o utiliza pra gerar o caminho de endereço do arquivo.
- `menu/0`: usa `repeat` para repetir a interação até o usuário digitar 0.

## 3. Exemplos de consulta

As consultas são digitadas no prompt `?-` do SWI-Prolog, depois de carregar o `main.pl`. Execute na ordem, porque algumas dependem das anteriores.

### Consulta 1: criar um perfil

```prolog
criar_perfil(maria).
```

Saída esperada:

```
Perfil "maria" criado temporariamente. Será salvo ao sair.
```

### Consulta 2: registrar animes assistidos com avaliações

```prolog
salvar_anime("NANA", amou), salvar_anime("Cowboy Bebop", amou), salvar_anime("HELLSING", nao_gostou).
```

Saída esperada: uma mensagem para cada anime, no formato:

```
Anime "NANA" registrado como "amou" na memória (será salvo ao sair).
```

### Consulta 3: listar os animes que o usuário amou

```prolog
assistiu(Titulo, amou).
```

Saída esperada:

```
Titulo = "NANA" ;
Titulo = "Cowboy Bebop".
```

Para ver o segundo resultado, digite `;` depois do primeiro.

### Consulta 4: calcular a afinidade média por gênero e tag

```prolog
calcular_medias_itens([item_peso(genero("Drama"), 2), item_peso(genero("Drama"), 2), item_peso(genero("Drama"), -1), item_peso(tag("Band"), 2)], Medias).
```

Saída esperada:

```
Medias = [media_item(genero("Drama"), 1), media_item(tag("Band"), 2)].
```

O gênero Drama tem média (2 + 2 - 1) / 3 = 1.

### Consulta 5: pontuar candidatos e descartar animes já assistidos

```prolog
pontuar_candidatos([cand("Anime X", ["Drama"], ["Band"]), cand("NANA", ["Drama"], [])], [media_item(genero("Drama"), 1), media_item(tag("Band"), 2)], [assistiu("NANA", amou)], Pontuados).
```

Saída esperada:

```
Pontuados = [3-"Anime X"].
```

O anime NANA é descartado por já ter sido assistido, e Anime X recebe 1 + 2 = 3 pontos.
