/*
 * https://www.w3.org/TR/turtle/#grammar-production-IRIREF
 */

%Start doublequotedstring singlequotedstring iriref_type_literal local lang_literal
%{
#include "term.h"
#include "nquads_parser.h"

typedef struct releaseList {
	void* item;
	struct releaseList* next;
} ReleaseList;

int yyerror(char *s);

char* gen_string(const char*, size_t len);
void nquads_scanner_tidy_up();

ReleaseList *release_list = NULL;
%}

%option noyywrap
%option header-file="nquads_scanner.h"

letter [a-zA-Z]
digit [0-9]
alfa [a-zA-Z0-9_]
whitesp [ \t]

local ([_][:][A-Za-z][A-Za-z0-9]*)
pname ([A-Za-z][A-Za-z0-9]*)
lang ([A-Za-z][A-Za-z0-9\-]*)

hex [a-zA-Z0-9]
esc [_~.-!$&'()*+,;=/?#@%]
notiri [#x00-#x20<>"{}|^`\\]
pncharsbase [A-Z] | [a-z] | [#x00C0-#x00D6] | [#x00D8-#x00F6] | [#x00F8-#x02FF] | [#x0370-#x037D] | [#x037F-#x1FFF] | [#x200C-#x200D] | [#x2070-#x218F] | [#x2C00-#x2FEF] | [#x3001-#xD7FF] | [#xF900-#xFDCF] | [#xFDF0-#xFFFD] | [#x10000-#xEFFFF]


anglebrackiri ([^\x00-\x20<>"{}|^`\\])

langstring [a-zA-Z\-]+
echar ([\\][tbnrf"'\\])
uchar ("\\u"hex hex hex hex)
singlequotedstringval ([^\x27\x5C\x0A\x0D])+
doublequotedstringval ([^\x22\x5C\x0A\x0D])+
doublequotedstring_specialval (\\[\'\"\\nt])+
bigutf8 ([#xE0-#xE1])+
bnodeval [A-Za-z0-9_-]+
start2 [\xC1-\xDF]
start3 [\xE0-\xEF]
start4 [\xF0-\xF7]
cont [\x80-\xBF]


%%
<INITIAL>(<{anglebrackiri}+>) {
	yylval.myterm.type = 0;
	yylval.myterm.val = yytext + 1;
	yylval.myterm.len = yyleng - 2;
	yylval.myterm.suffix = NULL;
	yylval.myterm.suffix_len = 0;
	return IRIREF_T;
}

<INITIAL>"\"" {
	yylval.myterm.val = yytext + 1;
	BEGIN(doublequotedstring);
}
<doublequotedstring>({start2}{cont})+ {}
<doublequotedstring>({start3}{cont}{cont})+ {}
<doublequotedstring>({start4}{cont}{cont}{cont})+ {}
<doublequotedstring>([\x20\x21\x23-\x5B\x5D-\x7F])+ {}
<doublequotedstring>(\\[\'\"\\nt])+ {}
<doublequotedstring>(\\u{hex}{hex}{hex}{hex})+ {}
<doublequotedstring>(\\U{hex}{hex}{hex}{hex}{hex}{hex}{hex}{hex})+ {}
<INITIAL>"\'" {
	yylval.myterm.val = yytext + 1;
	BEGIN(singlequotedstring);
}
<singlequotedstring>({start2}{cont})+ {}
<singlequotedstring>({start3}{cont}{cont})+ {}
<singlequotedstring>({start4}{cont}{cont}{cont})+ {}
<singlequotedstring>([\x20\x21\x23-\x26\x28-\x5B\x5D-\x7F])+ {}
<singlequotedstring>(\\[\'\"\\nt]) {}
<singlequotedstring>(\\u{hex}{hex}{hex}{hex})+ {}
<singlequotedstring>(\\U{hex}{hex}{hex}{hex}{hex}{hex}{hex}{hex})+ {}
<doublequotedstring>"\"^^<" {
	yylval.myterm.len = yytext - yylval.myterm.val;
	BEGIN(iriref_type_literal);
}
<singlequotedstring>"\'^^<" {
	yylval.myterm.len = yytext - yylval.myterm.val;
	BEGIN(iriref_type_literal);
}
<iriref_type_literal>({anglebrackiri}+>) {
	yylval.myterm.type = 2;
	yylval.myterm.suffix = yytext;
	yylval.myterm.suffix_len = yyleng - 1;
	BEGIN(INITIAL);
	return TYPEDLITERAL_T;
}


<doublequotedstring>"\"@" {
	yylval.myterm.type = 3;
	yylval.myterm.len = yytext - yylval.myterm.val;
	BEGIN(lang_literal);
}
<singlequotedstring>"\'@" {
	yylval.myterm.type = 3;
	yylval.myterm.len = yytext - yylval.myterm.val;
	BEGIN(lang_literal);
}
<lang_literal>{lang} {
	yylval.myterm.suffix = yytext;
	yylval.myterm.suffix_len = yyleng;
	BEGIN(INITIAL);
	return LANGLITERAL_T;
}


<doublequotedstring>"\"" {
	yylval.myterm.len = yytext - yylval.myterm.val;
	yylval.myterm.type = 2;
	yylval.myterm.suffix = NULL;
	yylval.myterm.suffix_len = 0;
	BEGIN(INITIAL);
	return TYPEDLITERAL_T;
}
<singlequotedstring>"\'" {
	yylval.myterm.len = yytext - yylval.myterm.val;
	yylval.myterm.type = 2;
	yylval.myterm.suffix = NULL;
	yylval.myterm.suffix_len = 0;
	BEGIN(INITIAL);
	return TYPEDLITERAL_T;
}

<INITIAL>{local} {
	yylval.myterm.type = 1;
	yylval.myterm.val = yytext+2;
	yylval.myterm.len = yyleng-2;
	yylval.myterm.suffix = NULL;
	yylval.myterm.suffix_len = 0;
	BEGIN(INITIAL);
	return BNODE_T;
}

<INITIAL>{whitesp}* {}
<INITIAL>"\." {return END_TRIPLE;}
"\n" {yylineno++;}

. {
	//yyerror(yyscanner, "Unhandled symbol");
	yyerror("Unhandled symbol");
	yyterminate();
}

%%

char* gen_string(const char* input, size_t length){
	ReleaseList* tmp = malloc(sizeof(ReleaseList));
	char* ret = malloc(length+1);
	memcpy(ret, input, length);
	ret[length] = '\0';
	tmp->item = ret;
	tmp->next = release_list;
	release_list = tmp;
	return ret;
}

static void delete_string_stack(){
	ReleaseList *next, *current = release_list;
	while (current != NULL){
		next = current->next;
		free(current->item);
		free(current);
		current = next;
	}
	release_list = NULL;

}

void nquads_scanner_tidy_up(){
	delete_string_stack();
	//See https://stackoverflow.com/questions/43671389/minimal-bison-flex-generated-code-has-memory-leak
	yy_delete_buffer(YY_CURRENT_BUFFER);
	yylex_destroy();
}
