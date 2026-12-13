/* nquads_parser.y */

%{
#include "NQuadsRDF.h"
#include "term.h"
#include <stdio.h>
#include <string.h>

typedef struct s_MyTerm {
	unsigned int type;
	const char* val;
	size_t len;
	const char* suffix;
	size_t suffix_len;
} MyTerm;

int yyerror(char *s);
int yylex(void);

static TripleHandler* my_triplehandler;
static void* my_triplehandler_context;

extern void nquads_scanner_tidy_up();

void my_send_triple(MyTerm subject, MyTerm predicate, MyTerm object);
void my_send_quad(MyTerm subj, MyTerm pred, MyTerm obj, MyTerm graph);

%}

%code requires{
  typedef struct s_MyTerm {
    unsigned int type;
    const char* val;
    size_t len;
    const char* suffix;
    size_t suffix_len;
  } MyTerm;
}

%union{
  Term*		term_val;
  char*		string_val;
  MyTerm	myterm;
}



%start	statements

%token	<myterm>	IRIREF_T
%token	<myterm>	BNODE_T
%token	<myterm>	STRING_T TYPEDLITERAL_T LANGLITERAL_T
%type	<myterm>	subject predicate object graphid langliteral typedliteral
%left	END_TRIPLE
%left	ATSIGN
%left	DOUBLECARET

%%

statements:	/* empty */
		| triple statements
		| quad statements
		;

quad:		subject predicate object graphid END_TRIPLE {my_send_quad($1, $2, $3, $4);};
triple:		subject predicate object END_TRIPLE {my_send_triple($1, $2, $3);};

subject:	IRIREF_T | BNODE_T ;

predicate:	IRIREF_T ;

object:		IRIREF_T
		| BNODE_T
		| LANGLITERAL_T
		| TYPEDLITERAL_T ;

graphid:	IRIREF_T
		| BNODE_T;



%%

int yyerror(char *s)
{
	extern int yylineno;	// defined and maintained in lex.c
	extern char *yytext;	// defined and maintained in lex.c
	fprintf(stderr, "ERROR at symbol %s on line %d\n", yytext, yylineno);
	return 1;
}

int nquads_parse(const char* input, TripleHandler* triplehandler, void* user)
{
	int err;
	extern FILE* yyin;
	FILE* myfile;
	if (triplehandler == NULL) return 1;
	myfile = fmemopen((void*) input, strlen(input), "r");
	if (myfile == NULL) return 1;
	my_triplehandler = triplehandler;
	my_triplehandler_context = user;
	yyin = myfile;
	err = yyparse();
	nquads_scanner_tidy_up();
	fclose(myfile);
	return err;
}

int nquads_parse_file(const char* filename, TripleHandler* triplehandler, void* user)
{
	int err;
	FILE* myfile;
	extern FILE* yyin;
	if (triplehandler == NULL) return 1;
	my_triplehandler = triplehandler;
	my_triplehandler_context = user;
	myfile = fopen(filename, "r");
	if (myfile == NULL){
		fprintf(stderr, "nquads_parser failed to open inputfile\n");
		return 1;
	}
	yyin = myfile;
	err = yyparse();
	nquads_scanner_tidy_up();
	fclose(myfile);
	return err;
}


static char* MyTerm2value(MyTerm x){
	char* ret;
	ret = malloc(x.len + 1);
	if(x.type == 2 || x.type == 3){
		size_t j=0;
		for(size_t i=0; i<x.len-1; i++){
			switch(x.val[i]){
				case '\\':
					ret[j]=x.val[i+1];
					i++;
					break;
				default:
					ret[j]=x.val[i];
			}
			j++;
		}
		ret[j] = x.val[x.len-1];
		ret[j+1] = '\0';
	} else {
		sprintf(ret, "%.*s", x.len, x.val);
	}
	return ret;
}

static char* MyTerm2suffix(MyTerm x){
	char* ret;
	ret = malloc(x.suffix_len + 1);
	sprintf(ret, "%.*s", x.suffix_len, x.suffix);
	return ret;
}


void my_send_triple(MyTerm subj_term, MyTerm pred_term, MyTerm obj_term){
	char *subj, *pred, *obj, *obj_suffix;
	subj = MyTerm2value(subj_term);
	pred = MyTerm2value(pred_term);
	obj = MyTerm2value(obj_term);
	if(obj_term.suffix != NULL){
		obj_suffix = malloc(obj_term.suffix_len + 1);
		sprintf(obj_suffix, "%.*s", obj_term.suffix_len,
						obj_term.suffix);
	} else {
		obj_suffix = NULL;
	}
	my_triplehandler(
		subj, subj_term.type,
		pred,
		obj, obj_suffix, obj_term.type,
		NULL, BNODE, my_triplehandler_context);
	free(subj);
	free(pred);
	free(obj);
	free(obj_suffix);
}

void my_send_quad(MyTerm subj_term, MyTerm pred_term, MyTerm obj_term, MyTerm graph_term)
{
	char *subj, *pred, *obj, *obj_suffix, *graph;
	subj = MyTerm2value(subj_term);
	pred = MyTerm2value(pred_term);
	obj = MyTerm2value(obj_term);
	graph = MyTerm2value(graph_term);
	if(obj_term.suffix != NULL){
		obj_suffix = malloc(obj_term.suffix_len + 1);
		sprintf(obj_suffix, "%.*s", obj_term.suffix_len,
						obj_term.suffix);
	} else {
		obj_suffix = NULL;
	}
	my_triplehandler(
		subj, subj_term.type,
		pred,
		obj, obj_suffix, obj_term.type,
		graph, graph_term.type, my_triplehandler_context);
	free(subj);
	free(pred);
	free(obj);
	free(obj_suffix);
	free(graph);
}
