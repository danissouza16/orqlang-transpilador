Trabalho Final INF1022 - Transpilador OrqLang -> Python
Daniel Santana Souza - 2310995

COMO COMPILAR (precisa de flex, bison e gcc)

    bison -d parser.y
    flex lexer.l
    gcc parser.tab.c lex.yy.c main.c -o orqc

COMO USAR

O programa recebe o arquivo .orq e o nome do arquivo .py que vai ser gerado:

    ./orqc Testes/teste1.orq teste1.py

Sem o segundo argumento, o Python e escrito na saida padrao:

    ./orqc Testes/teste1.orq

Para executar o .py gerado, a pasta orqlang-kit (a que tem runtime/) precisa
estar no PYTHONPATH:

    PYTHONPATH=caminho/para/orqlang-kit python3 teste1.py

No Windows (PowerShell):

    $env:PYTHONPATH="caminho\para\orqlang-kit"
    python teste1.py

Se tiver erro lexico ou sintatico, a mensagem aparece com a linha do erro e o
token, o programa retorna 1 e o arquivo .py nao e criado.


GRAMATICA FINAL

programa    -> INICIO comandos FIM
comandos    -> comando | comandos comando
comando     -> VAR ID = expr
             | SERVICO ID ( args ) saida
             | IMPRIMIR expr
             | SE expr ENTAO comandos FIM
             | SE expr ENTAO comandos SENAO comandos FIM
             | REPITA expr VEZES comandos FIM
             | PARALELO chamadas FIM
saida       -> -> ID | vazio
args        -> lista_args | vazio
lista_args  -> expr | lista_args , expr
chamadas    -> chamada_par chamada_par | chamadas chamada_par
chamada_par -> SERVICO ID ( args ) -> ID

expr        -> exp_ou
exp_ou      -> exp_ou OU exp_e | exp_e
exp_e       -> exp_e E exp_nao | exp_nao
exp_nao     -> NAO exp_nao | comparacao
comparacao  -> soma oprel soma | soma
oprel       -> == | != | > | < | >= | <=
soma        -> soma + termo | soma - termo | termo
termo       -> termo * unario | termo / unario | unario
unario      -> - unario | atomo
atomo       -> ID | NUM | STRING | VERDADEIRO | FALSO | ( expr )

A precedencia ficou na propria gramatica, um nivel para cada nao-terminal
(OU < E < NAO < comparacao < + - < * / < menos unario < atomo). As regras de
soma e termo sao recursivas a esquerda, entao + - * / associam a esquerda
(10 - 3 - 2 = 5). A comparacao nao e recursiva, entao 1 < x < 10 da erro de
sintaxe. O bison gera a tabela sem conflitos.

Os operadores logicos E, OU e NAO (opcionais) foram feitos e viram and, or e
not. NAO fica abaixo das comparacoes: NAO x > 3 e o mesmo que NAO (x > 3).


DECISOES DE TRADUCAO

- Cada regra devolve o trecho de Python como string. O codigo inteiro so fica
  pronto no final, na regra programa, e o main so grava o .py se a analise
  terminar sem erro.
- O Python gerado comeca com "from runtime.servicos import *" e importa tambem
  executar_paralelo do runtime auxiliar.
- VAR x = e vira x = e (serve para criar e para reatribuir).
- SERVICO f(a) -> x vira x = f(a). Sem -> vira so f(a). O nome do servico e
  copiado como esta, sem nenhuma regra especial por funcao.
- IMPRIMIR vira print, VERDADEIRO/FALSO viram True/False.
- SE vira if/else. Os blocos de dentro passam pela funcao indenta(), que poe 4
  espacos em cada linha, entao blocos aninhados ficam com a indentacao certa.
- REPITA n VEZES vira "for __orq_iK in range(n):", com K diferente para cada
  REPITA do programa. O range(n) e calculado uma vez so, na entrada do laco,
  entao mudar n dentro do laco nao muda o numero de repeticoes.
- Nomes internos reservados: todo nome que o gerador cria (as variaveis de
  controle do REPITA e as auxiliares do PARALELO, __orq_args e __orq_res)
  comeca com __orq_. O lexer rejeita qualquer identificador do usuario que
  comece com esse prefixo (erro lexico), entao uma variavel do programa nunca
  colide com uma variavel do codigo gerado. Por exemplo, VAR _ = 5 seguido de
  IMPRIMIR _ dentro de um REPITA imprime 5 em todas as voltas.
- As expressoes sao copiadas com os parenteses que o usuario escreveu. Como a
  precedencia da OrqLang e igual a do Python, o resultado e o mesmo
  (2 + 3 * 4 = 14, (2 + 3) * 4 = 20, 5 / 2 = 2.5).
- PARALELO (bonus): as chamadas do bloco sao guardadas e no FIM do bloco o
  programa confere se nenhuma variavel de saida se repete e se nenhuma chamada
  usa a saida de outra. Depois gera:

      __orq_args = [(10,), (10,)]
      __orq_res = executar_paralelo([
          ("a", lambda: consultar_sistema_a(*__orq_args[0])),
          ("b", lambda: consultar_sistema_b(*__orq_args[1])),
      ])
      a = __orq_res["a"]
      b = __orq_res["b"]

  Os argumentos sao calculados antes de comecar a execucao paralela. A propria
  gramatica ja impede PARALELO com menos de 2 chamadas, chamada sem -> e
  qualquer outro comando dentro do bloco.


TESTES (pasta Testes)

teste1.orq  exemplo do enunciado (saida 180.0)
teste2.orq  expressoes e precedencia
teste3.orq  SE aninhado e REPITA (inclusive REPITA dentro de REPITA)
teste4.orq  servico sem retorno e operadores logicos
teste5.orq  PARALELO (bonus)
teste6.orq  variavel _ e i usadas dentro de REPITA aninhado (sem colisao com
            as variaveis de controle do laco)
As saidas esperadas estao em testeN_saida.txt. Os exemplos da pasta exemplos/
do kit tambem foram testados e deram as saidas de testes/*.esperado.txt.

Testes invalidos (todos sao rejeitados):
erro1_sem_entao.orq    -> Erro de sintaxe na linha 3: unexpected IMPRIMIR, expecting ENTAO
erro2_sem_fim.orq      -> Erro de sintaxe na linha 3: unexpected end of file
erro3_parenteses.orq   -> Erro de sintaxe na linha 2: unexpected SETA, expecting FECHAPAR
erro4_caractere.orq    -> Erro lexico na linha 2: caractere invalido '@'
erro5_operador.orq     -> Erro de sintaxe na linha 3: unexpected FIM
erro6_comparacao.orq   -> Erro de sintaxe na linha 2: unexpected MENOR
erro7_paralelo.orq     -> Erro no PARALELO: a variavel 'resultado' recebe o resultado de mais de uma chamada
erro8_prefixo.orq      -> Erro lexico na linha 2: identificador '__orq_i0' usa o prefixo reservado __orq_


LIMITACOES

- Para no primeiro erro, nao tem recuperacao de erro.
- Nao tem tabela de simbolos: variavel usada sem valor so da erro quando o
  Python roda. Tambem nao verifica se o servico existe ou quantos argumentos
  recebe (o Python acusa na execucao).
- A contagem do REPITA nao e verificada: se for negativa o laco nao roda, se
  for decimal o Python da erro.
- Strings nao aceitam aspas dentro (\") nem quebra de linha. A barra \ e
  copiada como esta, entao o Python interpreta sequencias como \n e \t.
- Nomes de variavel que sao palavras do Python (if, class, ...) podem dar
  problema no codigo gerado.
- Identificadores comecando com __orq_ sao reservados para o codigo gerado e
  dao erro lexico.
- Um PARALELO pode ter no maximo 50 chamadas.
