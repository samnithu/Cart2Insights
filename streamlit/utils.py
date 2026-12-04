"""Shared presentation helpers."""
import pandas as pd
import plotly.express as px


def number(value, decimals=0, suffix="", prefix=""):
    if pd.isna(value):
        return "N/A"
    return f"{prefix}{value:,.{decimals}f}{suffix}"


def bar(df, x, y, title, horizontal=False, labels=None):
    fig = px.bar(df, x=x, y=y, title=title,
                 orientation="h" if horizontal else "v", labels=labels or {},
                 color_discrete_sequence=["#2563EB"])
    if horizontal:
        fig.update_yaxes(autorange="reversed")
    fig.update_layout(margin=dict(l=15, r=15, t=55, b=15), height=390)
    return fig
