# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


async def run_alu(dut, a, b, opcode):
    # Load Operand A (mode = 01)
    dut.ui_in.value = a
    dut.uio_in.value = 0b00001
    await ClockCycles(dut.clk, 1)

    # Load Operand B (mode = 10)
    dut.ui_in.value = b
    dut.uio_in.value = 0b00010
    await ClockCycles(dut.clk, 1)

    # Compute (mode = 11, opcode in bits [4:2])
    dut.uio_in.value = (opcode << 2) | 0b11
    await ClockCycles(dut.clk, 1)

    # Hold for 1 cycle so registered outputs settle cleanly (safe for GL_TEST too)
    dut.uio_in.value = 0b00000
    await ClockCycles(dut.clk, 2)

    result = int(dut.uo_out.value)
    flags = (int(dut.uio_out.value) >> 5) & 0b111  # {flag_n, flag_c, flag_z}
    return result, flags


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start Registered 8-bit ALU test")

    # Set the clock period to 10 us (100 KHz)
    clock = Clock(dut.clk, 10, unit="us")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 1)

    # 1. ADD (20 + 30 = 50, flags: N=0, C=0, Z=0)
    res, flags = await run_alu(dut, 20, 30, 0b000)
    assert res == 50 and flags == 0b000, f"ADD failed: res={res}, flags={flags:03b}"

    # 2. ADD with Carry (200 + 100 = 44, C=1)
    res, flags = await run_alu(dut, 200, 100, 0b000)
    assert res == 44 and flags == 0b010, f"ADD carry failed: res={res}, flags={flags:03b}"

    # 3. SUB to Zero (25 - 25 = 0, Z=1)
    res, flags = await run_alu(dut, 25, 25, 0b001)
    assert res == 0 and flags == 0b001, f"SUB zero failed: res={res}, flags={flags:03b}"

    # 4. SUB underflow (20 - 30 = 246 / 0xF6, N=1, C=1, Z=0)
    res, flags = await run_alu(dut, 20, 30, 0b001)
    assert res == 246 and flags == 0b110, f"SUB underflow failed: res={res}, flags={flags:03b}"

    # 5. AND (0xAA & 0x0F = 0x0A)
    res, flags = await run_alu(dut, 0xAA, 0x0F, 0b010)
    assert res == 0x0A and flags == 0b000
