#include "NQuadsRDF.h"
#include <stdlib.h>
#include <stdio.h>
#include <getopt.h>
#include <string.h>

const char* input = NULL;

char* load_into_memory(const char* filepath);

static int parse_args(int argc, char *argv[]);
static bool test00();

int main(int argc, char *argv[]){
	int err;
	err = parse_args(argc, argv);
	if(err != 0){
		exit(EXIT_FAILURE);
	}
	err = EXIT_SUCCESS;
	if(!test00()){
		err = EXIT_FAILURE;
	}
	exit(err);
}

static int8_t myhandler(const char* subject, uint8_t subject_type,
                const char* predicate,
                const char* object, const char* object_suffix,
                uint8_t object_type,
                const char* graph_id, uint8_t graph_type,
                NQuadsSerializer* serializer)
{
	fprintf(stderr, "%s %s %s.\n", subject, predicate, object);
	return 0;
}

static bool test00(){
	int err;
	char* inputdata = load_into_memory(input);
	if(inputdata == NULL){
		return false;
	}
	err = nquads_parse(inputdata, (TripleHandler*) myhandler, NULL);
	//'{"literals":[null,true,false],"numbers":[333333333.3333333,1e+30,4.5,0.002,1e-27],"string":"€$\\u000f\\nA\'B\\"\\\\\\\\\\"/"}'
	free(inputdata);
	if(err != 0){
		fprintf(stderr, "nquads_parse returned failure\n");
		return false;
	} else {
		return true;
	}
}


static struct option parse_options[] = {
	{"input", required_argument, NULL, 'i'},
        {NULL, 0, NULL, 0}
};

static int parse_args(int argc, char *argv[]){
	int err = 0;
	int c = 0;
	int option_index;
	const char* tmp;
	while(c != -1){
		c = getopt_long(argc, argv, "i",
				parse_options, &option_index);
		switch(c){
			case -1: //end of arguments
				break;
			case 'i':
				input = optarg;
				break;
			default:
				fprintf(stderr, "unrecognized argument\n");
				err = 1;
				break;
		}
	}
	if(input == NULL){
		fprintf(stderr, "Missing input\n");
		err = 1;
	}
	return err;
}

char* load_into_memory(const char* filepath){
	char *ret;
	long fsize;
	FILE *f = fopen(filepath, "rb");
	if (f == NULL) {
		fprintf(stderr, "Couldnt open ''\n", filepath);
		return NULL;
	}
	fseek(f, 0, SEEK_END);
	fsize = ftell(f);
	rewind(f);

	ret = malloc(fsize + 1);
	fread(ret, fsize, 1, f);
	ret[fsize] = 0;
	fclose(f);
	return ret;
}
