%{
// Daniel Santana Souza - 2310995
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <ctype.h>

int yylex();
extern int yylineno;
extern FILE* yyin;

void yyerror(const char *msg) {
    if (strncmp(msg, "syntax error, ", 14) == 0) msg += 14;
    fprintf(stderr, "Erro de sintaxe na linha %d: %s\n", yylineno, msg);
}

// monta uma string nova no estilo do printf
char* texto(const char *formato, ...) {
    va_list args;
    va_start(args, formato);
    int tam = vsnprintf(NULL, 0, formato, args);
    va_end(args);
    char *res = malloc(tam + 1);
    va_start(args, formato);
    vsprintf(res, formato, args);
    va_end(args);
    return res;
}

// coloca 4 espacos no inicio de cada linha do bloco
char* indenta(char *bloco) {
    int linhas = 0;
    for (char *p = bloco; *p; p++) if (*p == '\n') linhas++;
    char *res = malloc(strlen(bloco) + 4 * linhas + 1);
    char *q = res;
    int inicio = 1;
    for (char *p = bloco; *p; p++) {
        if (inicio) { strcpy(q, "    "); q += 4; }
        *q++ = *p;
        inicio = (*p == '\n');
    }
    *q = '\0';
    return res;
}

// codigo Python do programa inteiro (so e preenchido se nao houver erro)
char *codigo = NULL;

// nomes internos do codigo gerado comecam com __orq_ (prefixo reservado:
// o lexer rejeita identificadores do usuario com esse prefixo, entao nao ha
// colisao). Cada REPITA ganha a sua propria variavel de controle.
int num_repita = 0;

// chamadas do bloco PARALELO atual (nao pode ter PARALELO dentro de PARALELO)
#define MAX_PAR 50
char *par_func[MAX_PAR], *par_args[MAX_PAR], *par_saida[MAX_PAR];
int par_n = 0;

// verifica se o identificador nome aparece em args (fora de strings)
int usa_variavel(char *args, char *nome) {
    int i = 0;
    while (args[i]) {
        if (args[i] == '"') {
            i++;
            while (args[i] && args[i] != '"') i++;
            if (args[i]) i++;
        } else if (isalpha(args[i]) || args[i] == '_') {
            int ini = i;
            while (isalnum(args[i]) || args[i] == '_') i++;
            if ((int)strlen(nome) == i - ini && strncmp(args + ini, nome, i - ini) == 0) return 1;
        } else {
            i++;
        }
    }
    return 0;
}

char* gera_paralelo() {
    for (int i = 0; i < par_n; i++) {
        for (int j = 0; j < par_n; j++) {
            if (i == j) continue;
            if (j < i && strcmp(par_saida[i], par_saida[j]) == 0) {
                fprintf(stderr, "Erro no PARALELO: a variavel '%s' recebe o resultado de mais de uma chamada\n", par_saida[i]);
                exit(1);
            }
            if (usa_variavel(par_args[i], par_saida[j])) {
                fprintf(stderr, "Erro no PARALELO: a chamada a '%s' usa '%s', que e resultado de outra chamada do bloco\n", par_func[i], par_saida[j]);
                exit(1);
            }
        }
    }
    // os argumentos sao avaliados antes de comecar a execucao paralela
    char *res = strdup("__orq_args = [");
    for (int i = 0; i < par_n; i++)
        res = texto("%s%s(%s%s)", res, i ? ", " : "", par_args[i], par_args[i][0] ? "," : "");
    res = texto("%s]\n__orq_res = executar_paralelo([\n", res);
    for (int i = 0; i < par_n; i++)
        res = texto("%s    (\"%s\", lambda: %s(*__orq_args[%d])),\n", res, par_saida[i], par_func[i], i);
    res = texto("%s])\n", res);
    for (int i = 0; i < par_n; i++)
        res = texto("%s%s = __orq_res[\"%s\"]\n", res, par_saida[i], par_saida[i]);
    par_n = 0;
    return res;
}
%}

%define parse.error verbose

%union {
    char* str;
}

%token <str> NUM BOOL ID STRING
%token INICIO FIM VAR SERVICO IMPRIMIR SE ENTAO SENAO REPITA VEZES PARALELO
%token E OU NAO
%token SETA IGUAL DIF MAIORIG MENORIG MAIOR MENOR ATRIB
%token MAIS MENOS VEZES_OP DIVIDE ABREPAR FECHAPAR VIRGULA

%type <str> comandos comando saida args lista_args
%type <str> expr exp_ou exp_e exp_nao comparacao soma termo unario atomo oprel

%%

programa:
    INICIO comandos FIM {
        codigo = texto("from runtime.servicos import *\n"
                       "from runtime.orqlang_runtime import executar_paralelo\n\n%s", $2);
    }
;

comandos:
    comando             { $$ = $1; }
  | comandos comando    { $$ = texto("%s%s", $1, $2); }
;

comando:
    VAR ID ATRIB expr {
        $$ = texto("%s = %s\n", $2, $4);
    }
  | SERVICO ID ABREPAR args FECHAPAR saida {
        if ($6) $$ = texto("%s = %s(%s)\n", $6, $2, $4);
        else    $$ = texto("%s(%s)\n", $2, $4);
    }
  | IMPRIMIR expr {
        $$ = texto("print(%s)\n", $2);
    }
  | SE expr ENTAO comandos FIM {
        $$ = texto("if %s:\n%s", $2, indenta($4));
    }
  | SE expr ENTAO comandos SENAO comandos FIM {
        $$ = texto("if %s:\n%selse:\n%s", $2, indenta($4), indenta($6));
    }
  | REPITA expr VEZES comandos FIM {
        $$ = texto("for __orq_i%d in range(%s):\n%s", num_repita++, $2, indenta($4));
    }
  | PARALELO chamadas FIM {
        $$ = gera_paralelo();
    }
;

saida:
    SETA ID   { $$ = $2; }
  | %empty    { $$ = NULL; }
;

args:
    lista_args  { $$ = $1; }
  | %empty      { $$ = strdup(""); }
;

lista_args:
    expr                        { $$ = $1; }
  | lista_args VIRGULA expr     { $$ = texto("%s, %s", $1, $3); }
;

/* PARALELO: duas ou mais chamadas, todas com -> */
chamadas:
    chamada_par chamada_par
  | chamadas chamada_par
;

chamada_par:
    SERVICO ID ABREPAR args FECHAPAR SETA ID {
        if (par_n == MAX_PAR) { fprintf(stderr, "Erro: PARALELO com chamadas demais\n"); exit(1); }
        par_func[par_n] = $2;
        par_args[par_n] = $4;
        par_saida[par_n] = $7;
        par_n++;
    }
;

/* expressoes, da menor para a maior precedencia:
   OU < E < NAO < comparacao < + - < * / < menos unario < atomo */
expr: exp_ou { $$ = $1; };

exp_ou:
    exp_ou OU exp_e     { $$ = texto("%s or %s", $1, $3); }
  | exp_e               { $$ = $1; }
;

exp_e:
    exp_e E exp_nao     { $$ = texto("%s and %s", $1, $3); }
  | exp_nao             { $$ = $1; }
;

exp_nao:
    NAO exp_nao         { $$ = texto("not %s", $2); }
  | comparacao          { $$ = $1; }
;

/* nao e recursiva, entao 1 < x < 10 da erro */
comparacao:
    soma oprel soma     { $$ = texto("%s %s %s", $1, $2, $3); }
  | soma                { $$ = $1; }
;

oprel:
    IGUAL { $$ = "=="; } | DIF { $$ = "!="; }
  | MAIOR { $$ = ">"; }  | MENOR { $$ = "<"; }
  | MAIORIG { $$ = ">="; } | MENORIG { $$ = "<="; }
;

soma:
    soma MAIS termo     { $$ = texto("%s + %s", $1, $3); }
  | soma MENOS termo    { $$ = texto("%s - %s", $1, $3); }
  | termo               { $$ = $1; }
;

termo:
    termo VEZES_OP unario   { $$ = texto("%s * %s", $1, $3); }
  | termo DIVIDE unario     { $$ = texto("%s / %s", $1, $3); }
  | unario                  { $$ = $1; }
;

unario:
    MENOS unario        { $$ = texto("-%s", $2); }
  | atomo               { $$ = $1; }
;

atomo:
    ID                          { $$ = $1; }
  | NUM                         { $$ = $1; }
  | STRING                      { $$ = $1; }
  | BOOL                        { $$ = $1; }
  | ABREPAR expr FECHAPAR       { $$ = texto("(%s)", $2); }
;

%%
