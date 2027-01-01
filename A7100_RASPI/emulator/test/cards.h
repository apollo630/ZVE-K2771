/* The cards of the A7100 and a real-looking bus cycle, out of A7100_V30IDE/sim/emu.c. Times in ns */
#ifndef CARDS_H
#define CARDS_H
#include <stdint.h>

int cards_main(int argc, char **argv);          /* options of emu.c; calls cards_run() in place of its own CPU */
void cards_run(void);

extern uint8_t *cards_mem;
int64_t cards_now(void);
void cards_go(int64_t until);                   /* the time goes on and the cards work */
int64_t cards_next(void);                       /* next event, or INT64_MAX */
int cards_stopped(void);
void cards_stop(const char *why);
void cards_check(void);                         /* time limit and "nothing printed any more" */
uint16_t cards_in(uint16_t port, int word, int *timeout);
void cards_out(uint16_t port, uint16_t v, int word, int *timeout);
int cards_intr(void), cards_nmi(void), cards_inta(void);
void cards_nmi_taken(void);
void cards_init(void);                          /* /INIT pulled: reset of all cards */
uint16_t cards_ide_in(uint16_t port, int word);
void cards_ide_out(uint16_t port, uint16_t v, int word);
void cards_ide_reset(void);
void cards_key(uint8_t c);                       /* a key of the real keyboard */
void cards_state(uint16_t cs, uint16_t ip, int64_t insns, int fast);    /* for the last line */
#endif
