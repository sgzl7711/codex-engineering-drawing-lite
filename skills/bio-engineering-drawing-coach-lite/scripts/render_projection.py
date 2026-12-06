"""Render a deterministic annotated drafting figure from a JSON specification."""

from __future__ import annotations

import argparse
import json
import os

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.font_manager import FontProperties, fontManager
from matplotlib.lines import Line2D
from matplotlib.patches import Circle


COLORS = {
    "given": "#111827",
    "axis": "#7c3aed",
    "aux": "#f59e0b",
    "result": "#2563eb",
    "hidden": "#4b5563",
    "error": "#dc2626",
    "note": "#047857",
    "guide": "#94a3b8",
}


def resolve_color(value):
    return COLORS.get(str(value).lower(), value)


def configure_font():
    candidates = [
        r"C:\Windows\Fonts\msyh.ttc",
        r"C:\Windows\Fonts\msyhbd.ttc",
        r"C:\Windows\Fonts\simhei.ttf",
        r"C:\Windows\Fonts\simsun.ttc",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                fontManager.addfont(path)
                prop = FontProperties(fname=path)
                plt.rcParams["font.family"] = prop.get_name()
                plt.rcParams["axes.unicode_minus"] = False
                return
            except Exception:
                continue


def draw_item(ax, item):
    kind = item["type"]
    color = resolve_color(item.get("color", "given"))
    linewidth = float(item.get("linewidth", 1.8))
    linestyle = item.get("linestyle", "-")

    if kind in ("line", "polyline"):
        points = item.get("points")
        if points is None:
            points = [item["start"], item["end"]]
        xs = [float(point[0]) for point in points]
        ys = [float(point[1]) for point in points]
        ax.plot(
            xs,
            ys,
            color=color,
            linewidth=linewidth,
            linestyle=linestyle,
            solid_capstyle="round",
            solid_joinstyle="round",
            zorder=int(item.get("zorder", 3)),
        )
        return

    if kind == "circle":
        center = item["center"]
        circle = Circle(
            (float(center[0]), float(center[1])),
            float(item["radius"]),
            fill=False,
            edgecolor=color,
            linewidth=linewidth,
            linestyle=linestyle,
            zorder=int(item.get("zorder", 3)),
        )
        ax.add_patch(circle)
        return

    if kind == "point":
        x, y = item["xy"]
        ax.plot(
            [float(x)],
            [float(y)],
            marker=item.get("marker", "o"),
            markersize=float(item.get("markersize", 4)),
            color=color,
            zorder=int(item.get("zorder", 5)),
        )
        label = item.get("label")
        if label:
            offset = item.get("label_offset", [3, 4])
            ax.text(
                float(x) + float(offset[0]),
                float(y) + float(offset[1]),
                str(label),
                color=color,
                fontsize=float(item.get("fontsize", 11)),
                zorder=6,
            )
        return

    if kind == "arrow":
        start = item["start"]
        end = item["end"]
        ax.annotate(
            "",
            xy=(float(end[0]), float(end[1])),
            xytext=(float(start[0]), float(start[1])),
            arrowprops={
                "arrowstyle": item.get("arrowstyle", "->"),
                "color": color,
                "linewidth": linewidth,
                "linestyle": linestyle,
            },
            zorder=int(item.get("zorder", 5)),
        )
        return

    if kind == "text":
        x, y = item["xy"]
        ax.text(
            float(x),
            float(y),
            str(item["text"]),
            color=color,
            fontsize=float(item.get("fontsize", 12)),
            ha=item.get("ha", "left"),
            va=item.get("va", "bottom"),
            rotation=float(item.get("rotation", 0)),
            zorder=int(item.get("zorder", 6)),
        )
        return

    raise ValueError("Unsupported item type: %s" % kind)


def add_legend(ax, entries):
    handles = []
    labels = []
    for entry in entries:
        color = resolve_color(entry.get("color", "given"))
        handles.append(
            Line2D(
                [0],
                [0],
                color=color,
                linewidth=float(entry.get("linewidth", 2)),
                linestyle=entry.get("linestyle", "-"),
            )
        )
        labels.append(str(entry["label"]))
    if handles:
        legend = ax.legend(
            handles,
            labels,
            loc="upper right",
            frameon=True,
            fontsize=10,
            borderpad=0.7,
            handlelength=2.4,
        )
        legend.get_frame().set_edgecolor("#cbd5e1")
        legend.get_frame().set_facecolor("#ffffff")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--spec", required=True)
    parser.add_argument("--out-dir", required=True)
    args = parser.parse_args()

    configure_font()
    with open(args.spec, "r", encoding="utf-8") as handle:
        spec = json.load(handle)

    os.makedirs(args.out_dir, exist_ok=True)
    width_px = int(spec.get("pixel_width", 1400))
    height_px = int(spec.get("pixel_height", 900))
    fig, ax = plt.subplots(figsize=(width_px / 150.0, height_px / 150.0))
    fig.patch.set_facecolor("white")
    ax.set_facecolor("white")

    for item in spec.get("items", []):
        draw_item(ax, item)

    xlim = spec.get("xlim")
    ylim = spec.get("ylim")
    if xlim:
        ax.set_xlim(float(xlim[0]), float(xlim[1]))
    if ylim:
        ax.set_ylim(float(ylim[0]), float(ylim[1]))
    if spec.get("equal_aspect", True):
        ax.set_aspect("equal", adjustable="box")

    ax.axis("off")
    title = spec.get("title", "")
    subtitle = spec.get("subtitle", "")
    if title:
        fig.suptitle(
            title,
            x=0.055,
            y=0.965,
            ha="left",
            fontsize=20,
            fontweight="bold",
            color="#0f172a",
        )
    if subtitle:
        ax.set_title(subtitle, loc="left", fontsize=12, color="#475569", pad=18)

    add_legend(ax, spec.get("legend", []))
    fig.tight_layout(rect=(0.035, 0.035, 0.98, 0.92))

    stem = str(spec.get("output_stem", "draft-step")).replace("/", "-").replace("\\", "-")
    png_path = os.path.join(args.out_dir, stem + ".png")
    svg_path = os.path.join(args.out_dir, stem + ".svg")
    fig.savefig(png_path, dpi=180, bbox_inches="tight", facecolor="white")
    fig.savefig(svg_path, bbox_inches="tight", facecolor="white")
    plt.close(fig)

    print(json.dumps({"png": png_path, "svg": svg_path}, ensure_ascii=False))


if __name__ == "__main__":
    main()
