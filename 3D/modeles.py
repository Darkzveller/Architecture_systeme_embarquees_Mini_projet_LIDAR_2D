"""Modèles mécaniques DE10-Lite et support DS-S006L. Toutes les cotes sont en mm."""

from math import atan2, degrees, hypot
from pathlib import Path

import cadquery as cq

OUT = Path(__file__).resolve().parent

# Même repère XY que DE10Lite_BoxV3.stl. Z=0 sur le dessus du PCB.
PCB_LENGTH, PCB_WIDTH, PCB_THICKNESS = 97.5, 80.0, 1.6
PCB_ORIGIN = (0.25, 0.50)
# Positions de montage du boîtier du dépôt, compatibles avec la vue de dessous Terasic.
REAR_HOLES = ((3.5, 77.3), (94.5, 77.3))
FRONT_HOLES = ((13.5, 18.8), (82.1, 18.8))
MOUNTING_HOLES = REAR_HOLES + FRONT_HOLES
HEADER_PITCH = 2.54
CASE_BOTTOM_Z = -5.2
VGA_RELIEF_Y = 76.65
VGA_RELIEF_Z = 13.5
M3_CLEARANCE = 3.5
SCREW_LENGTH = 28.0  # longueur de référence pour l'assemblage
PAD_THICKNESS = 0.035

SERVO_LENGTH, SERVO_WIDTH = 23.0, 12.0
SERVO_TAB_HEIGHT = 16.3  # depuis le bas du boîtier
SERVO_TAB_SPAN, SERVO_TAB_PITCH = 32.5, 27.8
AXLE_OFFSET = 5.5
PCB_CENTER = (PCB_ORIGIN[0] + PCB_LENGTH / 2, PCB_ORIGIN[1] + PCB_WIDTH / 2)
SERVO_X, SERVO_Y = PCB_CENTER[0] - AXLE_OFFSET, PCB_CENTER[1]
PLATE_BOTTOM, PLATE_TOP = 16.5, 22.0
ARM_WIDTH = 9.8
SOCKET_CLEARANCE = 0.40  # jeu total hors des nervures
RIB_INTERFERENCE = 0.20  # serrage total entre les deux sommets
RIB_LENGTH = 2.8
ENTRY_CHAMFER_HEIGHT, ENTRY_CHAMFER_WIDTH = 1.0, 0.65


def box(x0, y0, z0, x1, y1, z1):
    return (
        cq.Workplane("XY")
        .box(x1 - x0, y1 - y0, z1 - z0, centered=(False, False, False))
        .translate((x0, y0, z0))
        .val()
    )


def cylinder(x, y, z, diameter, height):
    return cq.Solid.makeCylinder(diameter / 2, height, cq.Vector(x, y, z))


def rounded_box(x0, y0, z0, x1, y1, z1, radius):
    return (
        cq.Workplane(obj=box(x0, y0, z0, x1, y1, z1))
        .edges("|Z")
        .fillet(radius)
        .val()
    )


def compound(shapes):
    return cq.Compound.makeCompound(list(shapes))


def support_arm(start, end):
    x0, y0 = start
    x1, y1 = end
    dx, dy = x1 - x0, y1 - y0
    return (
        cq.Workplane("XY", origin=((x0 + x1) / 2, (y0 + y1) / 2, PLATE_BOTTOM))
        .slot2D(hypot(dx, dy) + ARM_WIDTH, ARM_WIDTH, degrees(atan2(dy, dx)))
        .extrude(PLATE_TOP - PLATE_BOTTOM)
        .val()
    )


def mounting_foot(x, y):
    foot = cq.Solid.makeCone(
        3.2, 4.25, PLATE_BOTTOM + 0.2 - PAD_THICKNESS,
        cq.Vector(x, y, PAD_THICKNESS),
    )
    if (x, y) == REAR_HOLES[1]:
        # Tronquer le pied sous la platine pour passer près de la bride du VGA.
        relief = box(87, 67, -1, 102, VGA_RELIEF_Y, VGA_RELIEF_Z)
        foot = foot.cut(relief)
    return foot


def make_support():
    saddle = rounded_box(
        SERVO_X - 18.1, SERVO_Y - 10.1, PLATE_BOTTOM,
        SERVO_X + 18.1, SERVO_Y + 10.1, PLATE_TOP, 3.0,
    )
    arms = []
    for rear, front, side in zip(REAR_HOLES, FRONT_HOLES, (-1, 1)):
        saddle_x = SERVO_X + side * 14.0
        arms.append(support_arm(rear, (saddle_x, SERVO_Y + 5.0)))
        # Le début parallèle au bord laisse passer les fiches du connecteur Arduino bas.
        bend = (front[0], 26.5)
        arms.extend((
            support_arm(front, bend),
            support_arm(bend, (saddle_x, SERVO_Y - 5.0)),
        ))
    feet = [mounting_foot(x, y) for x, y in MOUNTING_HOLES]
    bores = [cylinder(x, y, -1, M3_CLEARANCE, PLATE_TOP + 2) for x, y in MOUNTING_HOLES]
    plate = saddle.fuse(*arms, *feet).cut(*bores)

    opening_x = SERVO_LENGTH + SOCKET_CLEARANCE
    opening_y = SERVO_WIDTH + SOCKET_CLEARANCE
    # La section de découpe laisse une nervure au milieu de chaque paroi longue.
    x, y = opening_x / 2, opening_y / 2
    rib_y = (SERVO_WIDTH - RIB_INTERFERENCE) / 2
    h = RIB_LENGTH / 2
    def profile(half_x, half_y, rib_tip):
        return [(-half_x, -half_y), (-h, -half_y), (0, -rib_tip), (h, -half_y),
                (half_x, -half_y), (half_x, half_y), (h, half_y), (0, rib_tip),
                (-h, half_y), (-half_x, half_y)]

    outline = profile(x, y, rib_y)
    chamfer_z = PLATE_TOP - ENTRY_CHAMFER_HEIGHT
    socket = (
        cq.Workplane("XY", origin=(SERVO_X, SERVO_Y, PLATE_BOTTOM - 1))
        .polyline(outline).close().extrude(chamfer_z - PLATE_BOTTOM + 1.1)
        .val()
    )
    entry_x, entry_y = x + ENTRY_CHAMFER_WIDTH, y + ENTRY_CHAMFER_WIDTH
    lead_in = (
        cq.Workplane("XY", origin=(SERVO_X, SERVO_Y, chamfer_z))
        .polyline(outline).close()
        .workplane(offset=ENTRY_CHAMFER_HEIGHT)
        .polyline(profile(entry_x, entry_y, entry_y - 0.01)).close()
        .loft(ruled=True)
        .val()
    )
    # Le chanfrein recouvre la section nominale, y compris les sommets des nervures.
    return plate.cut(socket, lead_in).clean()


def add(assembly, shape, name, color):
    assembly.add(shape, name=name, color=cq.Color(*color))


def make_gpio():
    x, y = PCB_ORIGIN
    # Grille de soudure relevée sur la vue de dessous Terasic, ramenée au repère du PCB.
    pin_count = 20
    first_x = x + 24.4
    first_y = y + 74.65
    grid_center_x = first_x + (pin_count - 1) * HEADER_PITCH / 2
    # Enveloppe estimée d'après les vues Terasic. Le flanc arrière reste en retrait de 0,15 mm.
    rear_y = y + PCB_WIDTH - 0.15
    front_y = rear_y - 8.25
    x0, x1 = grid_center_x - 29.3, grid_center_x + 29.3
    housing = rounded_box(x0, front_y, 0, x1, rear_y, 9.0, 0.65)
    cavity = box(x0 + 1.0, front_y + 1.0, 2.0, x1 - 1.0, rear_y - 1.0, 9.2)
    keyway = box(grid_center_x - 2.15, front_y - 0.1, 4.2,
                 grid_center_x + 2.15, front_y + 1.1, 9.2)
    pins = []
    for col in range(pin_count):
        cx = first_x + col * HEADER_PITCH
        for cy in (first_y, first_y + HEADER_PITCH):
            pins.append(box(cx - 0.31, cy - 0.31, 2.0, cx + 0.31, cy + 0.31, 7.0))
    return housing.cut(cavity, keyway), compound(pins)


def make_board():
    board = cq.Assembly(name="DE10-Lite")
    x, y = PCB_ORIGIN
    pcb = rounded_box(x, y, -PCB_THICKNESS, x + PCB_LENGTH, y + PCB_WIDTH, 0, 0.45)
    pcb = pcb.cut(*(cylinder(hx, hy, -2, 3.2, 3) for hx, hy in MOUNTING_HOLES))
    add(board, pcb, "PCB 97.5 x 80 mm", (0.035, 0.18, 0.40))
    black, chips = (0.09, 0.10, 0.12), (0.14, 0.15, 0.17)
    metal, gold = (0.65, 0.70, 0.75), (0.78, 0.61, 0.26)
    pads = [cylinder(hx, hy, z, 6.0, PAD_THICKNESS)
            .cut(cylinder(hx, hy, z - 0.1, 3.2, 0.2))
            for hx, hy in MOUNTING_HOLES for z in (0, -PCB_THICKNESS - PAD_THICKNESS)]
    add(board, compound(pads), "Pastilles des quatre fixations", gold)

    gpio, pins = make_gpio()
    add(board, gpio, "Connecteur GPIO 2 x 20", black)
    add(board, compound(pins), "Broches GPIO", gold)

    # Quatre barrettes distinctes, repérées par leurs soudures dans la vue de dessous.
    for label, first_x, row_y, count in (
        ("Arduino JP2", 24.8, 66.25, 10),
        ("Arduino JP3", 51.6, 66.25, 8),
        ("Arduino JP7", 33.9, 18.25, 8),
        ("Arduino JP8", 56.8, 18.25, 6),
    ):
        xs = [x + first_x + i * HEADER_PITCH for i in range(count)]
        yc = y + row_y
        header = box(xs[0] - 1.35, yc - 1.35, 0, xs[-1] + 1.35, yc + 1.35, 8.3)
        openings = [box(cx - 0.45, yc - 0.45, 5.5, cx + 0.45, yc + 0.45, 8.5)
                    for cx in xs]
        add(board, header.cut(*openings), label, black)

    # Enveloppes des autres composants repérées dans la vue de dessus Terasic, fig. 1-2.
    usb = rounded_box(-4.5, 49.4, 0, 12.1, 63.6, 11.6, 0.60)
    usb = usb.cut(box(-4.7, 51.1, 1.4, 3.9, 61.9, 10.2))
    add(board, usb, "USB-B Blaster", metal)
    add(board, box(-3.2, 53.0, 4.3, 2.9, 60.0, 7.7), "Insert USB-B", black)
    add(board, rounded_box(82.5, 41.7, 0, 96.6, 73.1, 12.0, 0.65), "Corps VGA", black)
    vga = rounded_box(93.7, 40.5, 0.8, 98.35, 76.2, 13.0, 0.65)
    nose = rounded_box(97.9, 50.3, 2.5, 103.4, 66.3, 11.4, 0.85)
    port = vga.fuse(nose).cut(box(101.6, 51.4, 3.7, 103.6, 65.2, 10.2))
    add(board, port, "Bride et nez VGA", metal)
    add(board, box(101.6, 51.55, 3.85, 102.3, 65.05, 10.05), "Insert VGA", (0.08, 0.22, 0.55))

    for name, dimensions in (
        ("FPGA MAX 10", (39.0, 29.8, 0, 63.3, 53.7, 2.0)),
        ("SDRAM", (7.2, 31.7, 0, 30.2, 44.6, 1.4)),
        ("Controleur USB", (18.2, 47.8, 0, 33.2, 63.1, 1.5)),
        ("Accelerometre", (43.8, 58.2, 0, 47.4, 61.7, 0.95)),
    ):
        add(board, rounded_box(*dimensions, 0.35), name, chips)

    display_bodies, segments = [], []
    for i in range(6):
        x0 = 0.65 + 8.08 * i
        display_bodies.append(rounded_box(x0, 0.65, 0, x0 + 7.88, 14.6, 6.25, 0.27))
        for y0 in (3.3, 7.4, 11.5):
            segments.append(box(x0 + 2.2, y0, 6.25, x0 + 5.7, y0 + 0.68, 6.30))
        for y0 in (4.1, 8.2):
            for dx in (1.55, 5.87):
                segments.append(box(x0 + dx, y0, 6.25, x0 + dx + 0.68, y0 + 3.0, 6.30))
    add(board, compound(display_bodies), "Afficheurs 7 segments", (0.36, 0.38, 0.41))
    add(board, compound(segments), "Segments des afficheurs", (0.53, 0.55, 0.48))

    switches, tabs, leds = [], [], []
    for i in range(10):
        sx = 50.2 + i * 5.03
        switches.append(box(sx - 1.9, 1.0, 0, sx + 1.9, 10.9, 4.5))
        tabs.append(box(sx - 0.95, 4.6, 4.5, sx + 0.95, 7.2, 7.1))
        leds.append(box(sx - 0.65, 13.55, 0, sx + 0.65, 15.05, 0.85))
    add(board, compound(switches), "Dix interrupteurs", metal)
    add(board, compound(tabs), "Curseurs", black)
    add(board, compound(leds), "Dix LED", (0.67, 0.13, 0.09))
    add(board, compound(box(88.1, v, 0, 96.4, v + 6.3, 3.2) for v in (18.3, 26.0)),
        "Boutons poussoirs", metal)
    add(board, compound(cylinder(92.1, v, 3.2, 3.4, 1.5) for v in (21.45, 29.15)),
        "Actionneurs des boutons", black)
    add(board, box(0.75, 18.3, 0, 6.1, 23.5, 5.65), "Entree 5V 2 broches", (0.87, 0.87, 0.83))
    return board


def make_servo():
    # Corps nominal et pattes selon le plan DFRobot. Axe et capot simplifiés.
    x, y = SERVO_X, SERVO_Y
    axle = x + AXLE_OFFSET
    bottom = PLATE_TOP - SERVO_TAB_HEIGHT
    body = rounded_box(x - 11.5, y - 6, bottom, x + 11.5, y + 6, bottom + 23.2, 0.65)
    tabs = rounded_box(
        x - SERVO_TAB_SPAN / 2, y - 6, PLATE_TOP,
        x + SERVO_TAB_SPAN / 2, y + 6, PLATE_TOP + 2.25, 0.45,
    )
    for s in (-1, 1):
        hx = x + s * SERVO_TAB_PITCH / 2
        tabs = tabs.cut(cylinder(hx, y, PLATE_TOP - 1, 2.2, 4.5))
        tabs = tabs.cut(box(min(hx, hx + 3 * s), y - 0.68, PLATE_TOP - 1,
                            max(hx, hx + 3 * s), y + 0.68, PLATE_TOP + 3))
    cap = cylinder(axle, y, bottom + 23.1, 11.5, 4.2).fuse(
        cylinder(x - 1.1, y, bottom + 23.1, 6.5, 4.2)
    )
    spline = cylinder(axle, y, bottom + 27.3, 4.6, 2.65).cut(
        cylinder(axle, y, bottom + 28.0, 1.35, 2.2)
    )
    servo = cq.Assembly(name="DS-S006L")
    add(servo, body.fuse(tabs, cap).clean(), "Boitier et pattes", (0.12, 0.19, 0.31))
    add(servo, spline, "Axe de sortie", (0.87, 0.88, 0.83))
    return servo, body


def make_hardware():
    screws = cq.Assembly(name="Fixations M3")
    for x, y in MOUNTING_HOLES:
        washer = cylinder(x, y, PLATE_TOP, 7, 0.5).cut(cylinder(x, y, PLATE_TOP - 0.1, 3.2, 0.7))
        screw = cylinder(x, y, PLATE_TOP + 0.5 - SCREW_LENGTH, 3, SCREW_LENGTH)
        head = cylinder(x, y, PLATE_TOP + 0.5, 5.6, 2.7).cut(
            cq.Workplane("XY", origin=(x, y, PLATE_TOP + 2)).polygon(6, 2.7).extrude(1.3).val()
        )
        add(screws, compound((screw, head, washer)), f"Vis et rondelle x={x}", (0.74, 0.76, 0.80))
    return screws


def print_orientation(support):
    # La face d'insertion (plane) plaque sur le plateau d'impression.
    flipped = support.rotate((0, 0, 0), (1, 0, 0), 180)
    bounds = flipped.BoundingBox()
    return flipped.translate((-bounds.xmin, -bounds.ymin, -bounds.zmin))


def make_assembly(board, support):
    servo, _ = make_servo()
    installed = cq.Assembly(name="Montage DE10-Lite - DS-S006L")
    installed.add(board, name="Carte DE10-Lite")
    add(installed, support, "Support imprime", (0.95, 0.35, 0.095))
    installed.add(servo, name="Servo DS-S006L")
    installed.add(make_hardware(), name="Visserie")
    return installed


def main():
    support = make_support()
    board = make_board()
    installed = make_assembly(board, support)
    board.export(str(OUT / "carte_de10-lite.step"))
    installed.export(str(OUT / "assemblage_de10-lite_ds-s006l.step"))
    printable = print_orientation(support)
    cq.exporters.export(printable, str(OUT / "support_ds-s006l.step"))
    printable.exportStl(str(OUT / "support_ds-s006l.stl"), tolerance=0.01, angularTolerance=0.10)


if __name__ == "__main__":
    main()
