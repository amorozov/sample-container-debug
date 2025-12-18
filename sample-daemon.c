#include <stdio.h>
#include <unistd.h>

int main(void) {
	for(unsigned n=0;;++n) {
		printf("Hello world #%d\n", n);
		sleep(10);
	}
	return 0;
}
