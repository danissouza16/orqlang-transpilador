// Daniel Santana Souza - 2310995
#include <stdio.h>
#include <stdlib.h>

extern int yyparse();
extern FILE *yyin;
extern char *codigo;

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Uso: %s arquivo.orq [saida.py]\n", argv[0]);
        return 1;
    }

    yyin = fopen(argv[1], "r");
    if (!yyin) {
        perror("Erro ao abrir arquivo");
        return 1;
    }

    int erro = yyparse();
    fclose(yyin);
    if (erro) return 1;

    // sem o segundo argumento, o Python vai para a saida padrao
    FILE *saida = stdout;
    if (argc > 2) {
        saida = fopen(argv[2], "w");
        if (!saida) {
            perror("Erro ao criar arquivo de saida");
            return 1;
        }
    }
    fputs(codigo, saida);
    if (saida != stdout) fclose(saida);
    return 0;
}
