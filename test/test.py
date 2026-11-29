"""Measure the external audio edges. Works with the RTL or the GL netlist."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge, Timer, with_timeout
from cocotb.utils import get_sim_time

CLOCK_NS = 15625
PERIODS = [122, 109, 97, 92, 82, 73, 65, 61]


async def start(dut):
    dut.ui_in.value = 0
    dut.rst_n.value = 0
    cocotb.start_soon(Clock(dut.clk, CLOCK_NS, unit="ns").start())
    await ClockCycles(dut.clk, 5)
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) == 0
    dut.rst_n.value = 1


async def controls(dut, value):
    await FallingEdge(dut.clk)
    dut.ui_in.value = value


async def begin_note(dut, selection):
    await controls(dut, selection)
    await ClockCycles(dut.clk, 6)
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) == 0
    dut.ui_in.value = selection | 0x80
    return await next_edge(dut)


async def next_edge(dut):
    await with_timeout(dut.uo_out.value_change, CLOCK_NS * 140, "ns")
    # Allow separate output buffers to settle in a gate-level simulation.
    await Timer(100, unit="ns")
    assert int(dut.uo_out.value) in (0, 3)
    return float(get_sim_time(unit="ns"))


@cocotb.test()
async def notes_release_live_changes_and_reset(dut):
    await start(dut)
    for note, half_period in enumerate(PERIODS):
        previous = await begin_note(dut, note)
        for _ in range(5):
            current = await next_edge(dut)
            assert round((current - previous) / CLOCK_NS) == half_period
            previous = current

    # Change pitch while held. An in-flight half-wave finishes first.
    await controls(dut, 0x80)
    previous = await next_edge(dut)
    previous = await next_edge(dut)
    current = await next_edge(dut)
    assert round((current - previous) / CLOCK_NS) == PERIODS[0]

    await FallingEdge(dut.clk)
    dut.rst_n.value = 0
    await RisingEdge(dut.clk)
    await Timer(100, unit="ns")
    assert int(dut.uo_out.value) == 0


@cocotb.test()
async def effects_and_rates(dut):
    await start(dut)
    # C4: check every half-wave for at least one full effect sequence.
    for mode in (1, 2, 3):
        for rate in range(4):
            selection = (rate << 5) | (mode << 3)
            tick = 4096 >> rate
            duration = tick * (18 if mode == 3 else 16)
            first = previous = await begin_note(dut, selection)
            while True:
                elapsed = round((previous - first) / CLOCK_NS)
                if elapsed >= duration:
                    break
                step = elapsed // tick
                if mode == 1:
                    expected = 122 + (0, 1, 2, 1, 0, -1, -2, -1)[step % 8]
                elif mode == 2:
                    expected = (122, 82, 61, 82)[(step // 4) % 4]
                else:
                    expected = 61 + 4 * min(step, 15)
                current = await next_edge(dut)
                assert round((current - previous) / CLOCK_NS) == expected, (
                    mode, rate, elapsed, expected
                )
                previous = current

    # Change from a held laser tail to arpeggio and back to laser, keeping gate high.
    await controls(dut, 0x90)
    await ClockCycles(dut.clk, 400)
    await controls(dut, 0x98)
    previous = await next_edge(dut)
    previous = await next_edge(dut)
    current = await next_edge(dut)
    assert round((current - previous) / CLOCK_NS) == 61
