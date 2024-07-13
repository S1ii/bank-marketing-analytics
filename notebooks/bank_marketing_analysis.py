from __future__ import annotations

import sys
import warnings
from pathlib import Path

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns


# -----------------------------
# Настройки
# -----------------------------
warnings.filterwarnings("ignore")

try:
    sys.stdout.reconfigure(encoding="utf-8")
except AttributeError:
    pass

plt.rcParams["figure.figsize"] = (12, 6)
plt.rcParams["font.size"] = 11


BASE_DIR = Path(__file__).resolve().parent.parent
DATA_PATH = BASE_DIR / "data" / "bank-additional-full.csv"
VIZ_DIR = BASE_DIR / "visualizations"
VIZ_DIR.mkdir(exist_ok=True, parents=True)


# -----------------------------
# Вспомогательные функции
# -----------------------------
def load_data(path: Path) -> pd.DataFrame:
    if not path.exists():
        raise FileNotFoundError(f"Файл не найден: {path}")

    df = pd.read_csv(path, sep=";")
    return df


def preprocess(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()

    # Целевая переменная
    df["target"] = (df["y"] == "yes").astype(int)

    # Возрастные группы
    df["age_group"] = pd.cut(
        df["age"],
        bins=[0, 25, 35, 45, 55, 65, 120],
        labels=["18-25", "26-35", "36-45", "46-55", "56-65", "65+"],
        right=True,
    )

    # Длительность звонка
    df["duration_min"] = df["duration"] / 60
    df["duration_group"] = pd.cut(
        df["duration_min"],
        bins=[0, 1, 3, 5, 10, 60],
        labels=["<1", "1-3", "3-5", "5-10", ">10"],
        right=True,
    )

    return df


def conversion_rate(df: pd.DataFrame) -> float:
    return df["target"].mean() * 100


def segment_stats(df: pd.DataFrame, col: str) -> pd.DataFrame:
    stats = (
        df.groupby(col)["target"]
        .agg(total="count", converted="sum", conv_rate="mean")
        .assign(conv_rate=lambda x: x["conv_rate"] * 100)
        .sort_values("conv_rate", ascending=False)
    )
    return stats


def savefig(filename: str) -> None:
    plt.tight_layout()
    plt.savefig(VIZ_DIR / filename, dpi=150, bbox_inches="tight")
    plt.close()


def find_breakpoint(df: pd.DataFrame, threshold: float) -> int | None:
    """
    Ищем первую минуту, после которой конверсия стабильно превышает threshold (%).
    """
    temp = df.copy()
    temp["duration_int"] = temp["duration_min"].astype(int)
    stats = temp[temp["duration_int"] <= 10].groupby("duration_int")["target"].mean() * 100

    for minute, conv in stats.items():
        if conv > threshold:
            return int(minute)
    return None


# -----------------------------
# Визуализации
# -----------------------------
def plot_target_distribution(df: pd.DataFrame) -> None:
    counts = df["target"].value_counts().sort_index()
    labels = ["No", "Yes"]

    plt.bar(labels, counts.values)
    plt.title("Итоги кампании")
    plt.ylabel("Количество клиентов")
    savefig("01_target_distribution.png")


def plot_age_distribution(df: pd.DataFrame) -> None:
    fig, axes = plt.subplots(1, 2, figsize=(14, 5))

    axes[0].hist(df["age"], bins=30, edgecolor="white")
    axes[0].set_title("Возраст клиентов")
    axes[0].set_xlabel("Возраст")
    axes[0].set_ylabel("Количество")

    sns.boxplot(x="y", y="age", data=df, ax=axes[1])
    axes[1].set_title("Возраст vs результат")
    axes[1].set_xlabel("Результат")
    axes[1].set_ylabel("Возраст")

    savefig("02_age_distribution.png")


def plot_segments(df: pd.DataFrame, base_conv: float) -> None:
    fig, axes = plt.subplots(2, 2, figsize=(18, 12))

    for ax, col, title in [
        (axes[0, 0], "job", "Конверсия по профессии"),
        (axes[0, 1], "education", "Конверсия по образованию"),
        (axes[1, 0], "age_group", "Конверсия по возрастным группам"),
        (axes[1, 1], "marital", "Конверсия по семейному статусу"),
    ]:
        st = segment_stats(df, col)

        # age_group удобнее упорядочить вручную
        if col == "age_group":
            order = ["18-25", "26-35", "36-45", "46-55", "56-65", "65+"]
            st = st.reindex(order)

        ax.barh(st.index.astype(str), st["conv_rate"])
        ax.axvline(base_conv, linestyle="--")
        ax.set_title(title)
        ax.set_xlabel("Конверсия (%)")

    savefig("03_conversion_by_segments.png")


def plot_campaign_effectiveness(df: pd.DataFrame) -> None:
    fig, axes = plt.subplots(2, 2, figsize=(18, 12))

    # Месяцы
    month_order = ["mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    month_map = {
        "mar": "Март", "apr": "Апр", "may": "Май", "jun": "Июнь",
        "jul": "Июль", "aug": "Авг", "sep": "Сент", "oct": "Окт",
        "nov": "Ноя", "dec": "Дек",
    }

    month_stats = df.groupby("month")["target"].mean().reindex(month_order) * 100
    axes[0, 0].bar([month_map[m] for m in month_order], month_stats.values)
    axes[0, 0].set_title("Конверсия по месяцам")
    axes[0, 0].set_ylabel("Конверсия (%)")
    axes[0, 0].tick_params(axis="x", rotation=15)

    # Кол-во касаний
    df = df.copy()
    df["camp_cut"] = pd.cut(
        df["campaign"],
        bins=[0, 1, 2, 3, 4, 6, 10, 100],
        labels=["1", "2", "3", "4", "5-6", "7-10", ">10"],
    )
    camp_stats = df.groupby("camp_cut")["target"].mean() * 100
    axes[0, 1].bar(camp_stats.index.astype(str), camp_stats.values)
    axes[0, 1].set_title("Конверсия vs число звонков")
    axes[0, 1].set_xlabel("Звонков")
    axes[0, 1].set_ylabel("Конверсия (%)")

    # Итог прошлой кампании
    pout_map = {"success": "success", "failure": "failure", "nonexistent": "none"}
    pout = df["poutcome"].map(pout_map)
    pout_stats = df.assign(pout=pout).groupby("pout")["target"].mean() * 100
    axes[1, 0].bar(pout_stats.index.astype(str), pout_stats.values)
    axes[1, 0].set_title("Эффект прошлой кампании")
    axes[1, 0].set_ylabel("Конверсия (%)")

    # День недели
    day_order = ["mon", "tue", "wed", "thu", "fri"]
    day_map = {"mon": "Пн", "tue": "Вт", "wed": "Ср", "thu": "Чт", "fri": "Пт"}
    day_stats = df.groupby("day_of_week")["target"].mean().reindex(day_order) * 100
    axes[1, 1].plot([day_map[d] for d in day_order], day_stats.values, marker="o")
    axes[1, 1].set_title("Конверсия по дням недели")
    axes[1, 1].set_ylabel("Конверсия (%)")

    savefig("04_campaign_effectiveness.png")


def plot_duration(df: pd.DataFrame, base_conv: float) -> int | None:
    fig, axes = plt.subplots(1, 2, figsize=(14, 6))

    dur = segment_stats(df, "duration_group").reindex(["<1", "1-3", "3-5", "5-10", ">10"])
    axes[0].bar(dur.index.astype(str), dur["conv_rate"])
    axes[0].axhline(base_conv, linestyle="--")
    axes[0].set_title("Конверсия vs длительность разговора")
    axes[0].set_ylabel("Конверсия (%)")

    # KPI: точка перелома
    kpi = find_breakpoint(df, threshold=base_conv + 1)  # чуть выше средней
    sns.boxplot(x="y", y="duration_min", data=df[df["duration_min"] < 20], ax=axes[1])
    axes[1].set_title("Длительность звонка (до 20 мин)")
    axes[1].set_ylabel("Минуты")

    if kpi:
        axes[1].axhline(kpi, linestyle="--", label=f"KPI ~ {kpi} мин")
        axes[1].legend()

    savefig("05_duration_impact.png")
    return kpi


def plot_correlations(df: pd.DataFrame) -> None:
    cols = [
        "age", "duration", "campaign", "pdays", "previous",
        "emp.var.rate", "cons.price.idx", "cons.conf.idx",
        "euribor3m", "nr.employed", "target",
    ]
    corr = df[cols].corr()

    plt.figure(figsize=(10, 8))
    sns.heatmap(corr, annot=True, fmt=".2f", center=0, linewidths=0.5)
    plt.title("Корреляции численных признаков")
    savefig("06_correlation_matrix.png")


def plot_economic(df: pd.DataFrame) -> None:
    fig, axes = plt.subplots(1, 2, figsize=(16, 6))

    df = df.copy()

    df["eur_cut"] = pd.qcut(df["euribor3m"], 5)
    eur = df.groupby("eur_cut")["target"].mean() * 100
    axes[0].bar([f"{x.left:.2f}-{x.right:.2f}" for x in eur.index], eur.values)
    axes[0].set_title("Euribor 3m vs конверсия")
    axes[0].tick_params(axis="x", rotation=15)
    axes[0].set_ylabel("Конверсия (%)")

    df["cpi_cut"] = pd.qcut(df["cons.price.idx"], 5)
    cpi = df.groupby("cpi_cut")["target"].mean() * 100
    axes[1].bar([f"{x.left:.1f}-{x.right:.1f}" for x in cpi.index], cpi.values)
    axes[1].set_title("CPI vs конверсия")
    axes[1].tick_params(axis="x", rotation=15)

    savefig("07_economic_factors.png")


def main() -> None:
    df = load_data(DATA_PATH)
    df = preprocess(df)

    base_conv = conversion_rate(df)

    print(f"Записей: {len(df):,}")
    print(f"Конверсия: {base_conv:.2f}%")
    print(f"NaN: {df.isnull().sum().sum()}")

    plot_target_distribution(df)
    plot_age_distribution(df)
    plot_segments(df, base_conv)
    plot_campaign_effectiveness(df)
    kpi = plot_duration(df, base_conv)
    plot_correlations(df)
    plot_economic(df)

    print(f"\nГрафики сохранены в: {VIZ_DIR}")
    if kpi:
        print(f"KPI по длительности: ~ {kpi} мин")


if __name__ == "__main__":
    main()
