%{
// Daniel Santana Souza - 2310995
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "parser.tab.h"
%}

%option noyywrap yylineno nounput noinput

DIGITO       [0-9]
ID           [a-zA-Z_][a-zA-Z0-9_]*
STRING       \"[^\"\n]*\"

%%

"#"[^\n]*                 { }
[ \t\r\n]+                { }

"INICIO"                  { return INICIO; }
"FIM"                     { return FIM; }
"VAR"                     { return VAR; }
"SERVICO"                 { return SERVICO; }
"IMPRIMIR"                { return IMPRIMIR; }
"SE"                      { return SE; }
"ENTAO"                   { return ENTAO; }
"SENAO"                   { return SENAO; }
"REPITA"                  { return REPITA; }
"VEZES"                   { return VEZES; }
"PARALELO"                { return PARALELO; }
"VERDADEIRO"              { yylval.str = strdup("True"); return BOOL; }
"FALSO"                   { yylval.str = strdup("False"); return BOOL; }
"E"                       { return E; }
"OU"                      { return OU; }
"NAO"                     { return NAO; }

"->"                      { return SETA; }
"=="                      { return IGUAL; }
"!="                      { return DIF; }
">="                      { return MAIORIG; }
"<="                      { return MENORIG; }
">"                       { return MAIOR; }
"<"                       { return MENOR; }
"="                       { return ATRIB; }
"+"                       { return MAIS; }
"-"                       { return MENOS; }
"*"                       { return VEZES_OP; }
"/"                       { return DIVIDE; }
"("                       { return ABREPAR; }
")"                       { return FECHAPAR; }
","                       { return VIRGULA; }

{DIGITO}+"."{DIGITO}+     { yylval.str = strdup(yytext); return NUM; }
{DIGITO}+                 { yylval.str = strdup(yytext); return NUM; }
{STRING}                  { yylval.str = strdup(yytext); return STRING; }
\"[^\"\n]*                { fprintf(stderr, "Erro lexico na linha %d: string nao fechada\n", yylineno); exit(1); }
{ID}                      {
                              if (strncmp(yytext, "__orq_", 6) == 0) {
                                  fprintf(stderr, "Erro lexico na linha %d: identificador '%s' usa o prefixo reservado __orq_\n", yylineno, yytext);
                                  exit(1);
                              }
                              yylval.str = strdup(yytext); return ID;
                          }

.                         { fprintf(stderr, "Erro lexico na linha %d: caractere invalido '%s'\n", yylineno, yytext); exit(1); }

%%
