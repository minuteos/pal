# Drivers

## The STM32 USART (`components/stm32-usart`)

An asynchronous serial port between two pipes, on the register block the
family's `hw` component brings. It is the role of the 1.x
`USARTInterruptReceiver` and `USARTInterruptTransmitter`, by copy
(`core`, `docs/handoff.md`, sequence 5): an interrupt handler moves bytes
between the data registers and two byte rings, and a task each way pumps
a ring to a pipe.

Its owner makes a `Usart` over an instance of the block, routes the
peripheral's interrupt to `OnInterrupt`, enables it, calls `Open` once
and runs `Receive` and `Transmit` as tasks (`samples/usart`).

- `Open` sets the divider it is given and leaves the frame as the
  peripheral's reset has it, 8N1.
- An overrun is counted, and the peripheral's flag cleared: a byte the
  receive ring had no room for, or the peripheral's own flag, which may
  stand for several bytes.
- `Receive` ends once its pipe is closed, which it sees at the next byte.

### The gate (`eng/check-usart.sh`)

The `samples/usart` echo, built for an STM32L476 by each installed
toolchain, runs on Renode's model of one (`targets/renode-stm32l476`).
The script feeds USART2 and compares what it sends: 320 bytes, 13 every
2 ms, come back in order; of 40 fed at once the first 32 come back and 8
are counted, the ring being 32 bytes. Thirteen, so that a transfer ends
inside a pipe's segment and the next straddles its end.

Renode's model is kind. It queues whatever it is fed, never raises an
overrun, has its transmit register always empty and ignores the divider.
So the gate measures the handler and the pumps moving bytes, and nothing
of a line's timing or of anything being full but the receive ring.

### Owed

- **The peripheral's overrun**, the divider and any timing on a real
  line: unmeasured, for the reason above.
- **Back-pressure**: a full pipe and a full transmit ring never occur in
  the gate, so the pumps' waits for room do not run there (`core`'s boot
  runs them, over a software interrupt).
- **An interrupt inside the ring's `Put` or `Take`**: the model is fed
  between runs, so none lands there (`core` injected one once, under
  QEMU's debugger stub).
- **Clock and pins.** They are the port's owner's to switch on: there is
  no RCC or GPIO component yet, and Renode asks for neither.
- **Stopping a receiver** on a silent line (`core`, `ByteRing.DrainTo`).
- **Frames other than 8N1**, and DMA.
