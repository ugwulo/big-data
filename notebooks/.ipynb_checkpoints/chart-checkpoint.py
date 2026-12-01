%matplotlib inline
import pandas as pd, matplotlib.pyplot as plt
from matplotlib.gridspec import GridSpec
import viz; viz.setup()

q1 = pd.read_csv("/work/results/q1.csv")   # e.g. hour, attack_cat, n
q2 = pd.read_csv("/work/results/q2.csv")   # e.g. attack_cat, avg_bytes

fig = plt.figure(figsize=(14, 8))
gs = GridSpec(2, 2, figure=fig)

ax1 = fig.add_subplot(gs[0, :])            # wide top panel
for cat, g in q1.groupby("attack_cat"):
    ax1.plot(g["hour"], g["n"], marker="o", ms=3, label=cat)
ax1.set(title="Attacks by hour of day", xlabel="Hour (UTC)", ylabel="Flow count")
ax1.legend(ncol=5, fontsize=8)

ax2 = fig.add_subplot(gs[1, 0])
ax2.barh(q2["attack_cat"], q2["avg_bytes"])
ax2.set(title="Mean bytes per flow", xlabel="Bytes", ylabel="Attack category")
ax2.set_xscale("log")

ax3 = fig.add_subplot(gs[1, 1])             # third panel from another query
ax3.set(title="...", xlabel="...", ylabel="...")

fig.suptitle("UNSW-NB15: Hive query dashboard", fontsize=14, fontweight="bold")
viz.save(fig, "hive_dashboard")
plt.show()