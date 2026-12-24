# hw — register blocks from SVDs

The register layer of this package: a peripheral's registers, fields,
instances and interrupt numbers, written out in C# from the vendor's
CMSIS-SVD description of the part. Nothing of the vendor's is compiled:
no CMSIS header is in a build, and no SVD is in this repository.

## What is generated

`hw/generate.sh` names, per family, an SVD at a revision of its upstream,
that file's hash and the peripherals to generate. It fetches the file,
refuses one with another hash, and runs `hw/gen` over the peripherals.
The output is checked in under `components/hw-<family>/`, one file per
block, and names the SVD and its version; a block the script no longer
names is removed. A family's target activates the component
(`targets/stm32l4`).

A block is a `[ByVal]` class, the shape `core` gives SysTick by hand
(`components/cortex-m/Cortex.cs`):

- a `volatile` field per register, at the SVD's offset;
- a mask constant per field, `REG_FIELD`, and `REG_FIELD_Pos` for a field
  wider than a bit;
- for the named peripheral and each one the SVD derives from it, an
  accessor at its base address and the interrupt numbers the SVD lists
  there.

The padding between registers is public like the registers: the emitted
struct keeps declaration order only among members of one access.

## What is refused

What `hw/gen` cannot emit faithfully it refuses, with a message: a block
that compiles and sits at the wrong offsets is worse than none.

- a file that is no SVD, or a peripheral it does not have or that takes
  its registers from another (name that one);
- a peripheral with no registers, with register arrays or with clusters;
- registers that share an offset (a timer's capture and compare), one
  not aligned to its own width, one that is not 8, 16 or 32 bits wide;
- a register or a field derived from another, and a derived peripheral
  that changes its registers;
- a field that does not fit its register;
- two members that would have one name, a name that is no identifier,
  two requested peripherals that would be one type;
- an interrupt listed with two numbers, an address beyond 32 bits;
- a number in binary notation, or an element the format requires and
  the file lacks.

## How right an SVD is

Measured on `STM32L4x6.svd` 1.5, against the CMSIS header of the
STM32L476.

- The USART: 11 registers, 5 instances, 115 fields. 97 fields match in
  name, position and width and none differs; 18 go by another name -
  single bits or halves of a field (`DEDT0`..., `ADD0_3`), another
  spelling (`NF` for `NE`, `DIV_Mantissa`), one misspelt (`TAINV` for
  `DATAINV`).
- Nine blocks were generated and transpiled (`GPIOA`, `RCC`, `RTC`,
  `I2C1`, `SPI1`, `DMA1`, `ADC1`, `LPUART1`, `FMC`): each of their 196
  registers sits at its SVD offset in the C++ built for the part.
- Over five of them and the USART, 905 fields were compared with the
  header. One differs: `RCC.ICSCR.HSITRIM` is seven bits in the SVD and
  five on the L476, because the file also covers a larger sibling.

## Owed

- **Patches.** A vendor's errors and one family's names against
  another's are to be corrected here, between the fetch and the
  generator. There is no patch yet and no format for one: the first
  driver needs none.
- **A test of the generator.** It was exercised by hand: the blocks
  above, and eleven small SVDs - nine of the refusals and two awkward
  valid layouts.
- **Clock enables.** The SVD has a peripheral's `RCC` bit by name only,
  not tied to the peripheral.
- **DMA requests**, which no SVD carries.
