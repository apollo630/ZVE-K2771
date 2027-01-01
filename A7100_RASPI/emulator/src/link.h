/* What the emulator needs from the FPGA. Orders of the CPU thread to the link thread, one at a time; the link thread owns the lines to the FPGA and
 * serves the KES. The protocol on these lines is not visible here (A7100_RASPI/protocol.md). Every order waits for its result.
 *
 * The link thread repeats a cycle that ended without the bus, and keeps the order of rule 4: levels() and a result are only visible when everything
 * that the KES wrote before is in the memory. */
#ifndef LINK_H
#define LINK_H

#include <stdint.h>

enum link_result {
    LINK_OK,
    LINK_TIMEOUT,                       /* nobody answered: data 00 */
    LINK_NO_REQUEST,                    /* interrupt acknowledge: INTR had gone */
    LINK_RESET,                         /* lost by RESET */
    LINK_REFUSED,                       /* write to the EPROMs */
};

/* levels() */
#define LINK_INTR 1
#define LINK_NMI 2                      /* edge, stays until clear() */
#define LINK_RESET_ON 4
#define LINK_RESET_SEEN 8               /* stays until clear() */

struct link {
    int (*io_read)(void *ctx, uint16_t port, int word, uint16_t *data);         /* word: only at an even address */
    int (*io_write)(void *ctx, uint16_t port, int word, uint16_t data);
    int (*mem_read)(void *ctx, uint32_t address, int word, uint16_t *data);     /* EPROMs; also the fetch for the LED RUN */
    int (*intack)(void *ctx, uint8_t *vector);
    void (*halt)(void *ctx);                                                    /* status HALT for the LED RUN */
    void (*init)(void *ctx);                                                    /* pulls /INIT for 10 ms */
    unsigned (*levels)(void *ctx);
    void (*clear)(void *ctx, unsigned bits);
};

#endif
