import matplotlib as mpl
import matplotlib.pyplot as plt
from pathlib import Path

FIG_DIR = Path("/work/figures")

# Okabe-Ito: colour-blind safe
PALETTE = ["#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00",
           "#56B4E9", "#F0E442", "#000000", "#999999", "#882255"]

CATS = ["Normal", "Generic", "Exploits", "Fuzzers", "DoS",
        "Reconnaissance", "Analysis", "Backdoor", "Shellcode", "Worms"]
CAT_COLORS = dict(zip(CATS, PALETTE))

DISPLAY = {"dos": "DoS"}
def label(c): return DISPLAY.get(c, c.capitalize())

def setup():
    mpl.rcParams.update({
        "figure.dpi": 110, "savefig.dpi": 200, "savefig.bbox": "tight",
        "figure.constrained_layout.use": True,
        "axes.prop_cycle": mpl.cycler(color=PALETTE),
        "axes.spines.top": False, "axes.spines.right": False,
        "axes.grid": True, "grid.alpha": 0.25,
        "axes.titlesize": 12, "axes.titleweight": "bold",
        "axes.labelsize": 10, "legend.frameon": False,
    })


def save(fig, name):
    FIG_DIR.mkdir(parents=True, exist_ok=True)
    fig.savefig(FIG_DIR / f"{name}.png")   # slides + report
    fig.savefig(FIG_DIR / f"{name}.svg")   # needed for vector