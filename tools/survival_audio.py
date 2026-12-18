"""Synthesize expedition interactions and the two suppressed gun reports."""
import numpy as np
from sound_design import add, band, metal, noise, reverb, ring, sine, tap, time, write


def render(name, samples):
    # Leave the sub-bass to gunshots and remove DC from saturated transients.
    write(name, band(samples, 48, 12500))


def pulse(t, start, length, frequency):
    """A radio tone with soft keying at both edges."""
    u = t - start
    edge = np.clip(np.minimum(u, length - u) / .006, 0, 1)
    return (sine(u, frequency) + .15 * sine(u, 2 * frequency)) * edge


def cache():
    t = time(.76)
    # Twin catches, a lifting lid, then a short rising pickup chime.
    x = tap(t, 213, 75, .052, .064)
    add(x, metal(.17, 785), .004, .67)
    add(x, metal(.17, 495), .064, .8)
    x += .49 * noise(t, 317, 2800) * np.exp(-((t - .155) / .057) ** 2)
    x += .47 * tap(t, 140, 83, .061, .222)
    x += .34 * ring(t, 587.33, .088, .23) + .42 * ring(t, 880, .12, .303)
    render("cache", reverb(np.tanh(x), .105, .21))


def heal():
    t = time(.89)
    # The injector vents over a double heartbeat. A soft chord confirms recovery.
    x = .69 * noise(t, 1350, 8200) * np.exp(-((t - .085) / .059) ** 2)
    add(x, metal(.12, 1065), .004, .39)
    x += .95 * tap(t, 150, 72, .062, .055) + .82 * tap(t, 167, 84, .052, .207)
    for freq, start in [(293.66, .207), (440, .274), (587.33, .352)]:
        attack = 1 - np.exp(-np.maximum(t - start, 0) / .013)
        x += .29 * ring(t, freq, .155, start) * attack
    render("heal", reverb(np.tanh(x), .12, .18))


def radio():
    t = time(.85)
    # Transceiver squelch on either side of a two-part acknowledgement.
    envelope = .16 + np.exp(-((t - .065) / .047) ** 2)
    envelope += .85 * np.exp(-((t - .588) / .042) ** 2)
    x = noise(t, 330, 5100) * envelope * np.clip((.642 - t) / .019, 0, 1)
    x += .47 * pulse(t, .135, .083, 1174.66)
    x += .34 * pulse(t, .294, .075, 587.33) + .4 * pulse(t, .389, .138, 880)
    x = band(np.tanh(x * 1.43), 375, 3030, 4)
    add(x, metal(.094, 760), .002, .54)
    add(x, metal(.094, 629), .623, .44)
    render("radio", x)


def beacon():
    # One isolated tick, retriggered by the game on each countdown second.
    t = time(.33)
    x = .61 * pulse(t, .003, .091, 1174.66)
    x += .62 * ring(t, 587.33, .078) + .39 * tap(t, 298, 115, .04)
    render("beacon", reverb(x, .064, .19))


def discard():
    t = time(.38)
    x = noise(t, 480, 5140) * np.exp(-((t - .076) / .046) ** 2)
    x += .81 * tap(t, 245, 98, .044, .138)
    add(x, metal(.16, 397), .137, .54)
    add(x, metal(.12, 288), .178, .25)
    render("discard", np.tanh(x))


def suppressed(name, pitch):
    t = time(.46)
    x = tap(t, pitch, 75, .037, .003)
    x += .48 * noise(t, 115, 1560) * np.exp(-t * 29)
    add(x, metal(.12, 722), .036, .42)
    add(x, metal(.093, 578), .080, .25)
    render(name, reverb(np.tanh(x * 1.4), .074, .18))


if __name__ == "__main__":
    cache()
    heal()
    radio()
    beacon()
    discard()
    suppressed("pistol_quiet", 482)
    suppressed("rifle_quiet", 370)
