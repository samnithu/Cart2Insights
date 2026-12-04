"""Cart2Insights: six-section MySQL-connected business dashboard."""
import os
from datetime import timedelta
import pandas as pd
import plotly.express as px
import streamlit as st
from sqlalchemy.exc import SQLAlchemyError
from database import make_engine, run_query
from queries import DATE_BOUNDS, STATES, QUERIES
from utils import number, bar

st.set_page_config(page_title="Cart2Insights", page_icon="📊", layout="wide")
st.title("Cart2Insights")
st.caption("E-commerce performance • Sales · Customers · Sellers · Delivery · Experience")

with st.sidebar:
    st.header("MySQL connection")
    host = st.text_input("Host", os.getenv("MYSQL_HOST", "localhost"))
    port = st.number_input("Port", min_value=1, max_value=65535, value=3306)
    username = st.text_input("Username", os.getenv("MYSQL_USER", "root"))
    password = st.text_input("Password", value=os.getenv("MYSQL_PASSWORD", ""), type="password")
    st.caption("Credentials are not written to project files.")
    if not password:
        st.info("Enter your local MySQL password to connect.")
        st.stop()

engine = make_engine(host, port, username, password)


def chart(fig):
    st.plotly_chart(fig, use_container_width=True)


def query(name):
    return run_query(engine, QUERIES[name], params)


def metric(col, label, value, decimals=0, prefix="", suffix=""):
    col.metric(label, number(value, decimals=decimals, prefix=prefix, suffix=suffix))


def main():
    global params
    bounds = run_query(engine, DATE_BOUNDS).iloc[0]
    if pd.isna(bounds.first_date) or pd.isna(bounds.last_date):
        st.warning("No orders available in the database.")
        return
    first = pd.Timestamp(bounds.first_date).date()
    last = pd.Timestamp(bounds.last_date).date()
    states = run_query(engine, STATES)["customer_state"].tolist()
    with st.sidebar:
        st.success("Connected to cart2insights")
        st.header("Filters")
        period = st.date_input("Purchase date range", value=(first, last),
                               min_value=first, max_value=last)
        state = st.selectbox("Customer state", ["All"] + states)
        section = st.radio("Analysis", ["Business Overview", "Sales Analysis", "Customer Analysis",
                         "Seller & Product Analysis", "Delivery Analysis", "Customer Experience"])
    if not isinstance(period, (tuple, list)) or len(period) != 2:
        st.info("Select both a start and end date.")
        return
    params = {"start_date": period[0], "end_date": period[1] + timedelta(days=1), "state": state}
    st.caption(f"Purchase dates: {period[0]} – {period[1]} | Customer state: {state}")
    st.subheader(section)
    st.caption("Amounts in Brazilian reais (R$). Revenue means gross delivered order value including freight; not net profit. Seller revenue excludes freight.")

    if section == "Business Overview":
        d = query("overview").iloc[0]
        cols = st.columns(3)
        metric(cols[0], "Delivered order value (revenue)", d.total_revenue, 2, "R$ ")
        metric(cols[1], "Total orders (all statuses)", d.total_orders)
        metric(cols[2], "Unique customers (all statuses)", d.total_customers)
        cols = st.columns(3)
        metric(cols[0], "Sellers with delivered orders", d.total_sellers)
        metric(cols[1], "Average delivered order value", d.average_order_value, 2, "R$ ")
        metric(cols[2], "Average delivered order rating", d.average_review_score, 2, suffix=" / 5")
        df = query("monthly_sales")
        chart(px.line(df, x="order_month", y="revenue", markers=True, title="Monthly delivered order value"))
        st.caption("Order value is assigned to the purchase month. Orders without known item values are excluded from monetary averages.")
    elif section == "Sales Analysis":
        df = query("monthly_sales")
        chart(px.line(df, x="order_month", y="revenue", markers=True, title="Monthly revenue trend"))
        left, right = st.columns(2)
        with left:
            chart(bar(query("category_sales").head(10), "revenue", "category", "Top categories by revenue", True))
        with right:
            chart(bar(query("location_sales"), "revenue", "state", "Sales by customer state", True))
        st.markdown("**Top-selling products by item count**")
        st.dataframe(query("top_products"), use_container_width=True, hide_index=True)
    elif section == "Customer Analysis":
        spending = query("customer_spending")
        a, b = st.columns(2)
        metric(a, "Customers with delivered orders", len(spending))
        repeat = spending.repeat_customer_indicator.sum()
        metric(b, "Repeat customer rate", repeat / len(spending) * 100 if len(spending) else None, 2, suffix="%")
        left, right = st.columns(2)
        with left:
            chart(bar(query("customer_distribution"), "customers", "state", "Customer distribution by state", True))
            st.caption("A customer can appear in more than one state if their orders use different recorded addresses.")
        with right:
            mix = pd.DataFrame({"Customer type": ["Single purchase", "Repeat"], "Customers": [len(spending)-repeat, repeat]})
            chart(px.bar(mix, x="Customer type", y="Customers", title="Repeat vs single-purchase customers"))
        st.markdown("**Top customers by delivered order spending**")
        st.dataframe(spending.head(10), use_container_width=True, hide_index=True)
        st.caption("Repeat status is measured within the selected period and customer-state filter, not lifetime retention.")
    elif section == "Seller & Product Analysis":
        sellers = query("seller_performance")
        left, right = st.columns(2)
        with left:
            chart(bar(sellers.head(10), "seller_revenue", "seller_id", "Top sellers by product sales", True))
        with right:
            chart(bar(query("category_sales").head(10), "items_sold", "category", "Items sold in top revenue categories", True))
        st.markdown("**Seller revenue and distinct order count**")
        st.dataframe(sellers.head(20), use_container_width=True, hide_index=True)
        st.markdown("**Seller ratings — order-level review proxy**")
        st.dataframe(query("seller_ratings").head(20), use_container_width=True, hide_index=True)
        st.caption("Order reviews are attributed once to each seller in an order; they are not direct seller ratings. Only sellers with at least 10 reviewed orders are shown.")
        st.markdown("**Product/category performance**")
        st.dataframe(query("category_sales"), use_container_width=True, hide_index=True)
    elif section == "Delivery Analysis":
        d = query("delivery_overview").iloc[0]
        cols = st.columns(3)
        metric(cols[0], "Average delivery duration", d.average_delivery_days, 2, suffix=" days")
        metric(cols[1], "On-time delivery rate", d.on_time_percent, 2, suffix="%")
        metric(cols[2], "Average signed delivery delay", d.average_delivery_delay, 2, suffix=" days")
        st.caption("Only delivered orders with known dates enter delivery metrics. Negative delay means early delivery.")
        left, right = st.columns(2)
        with left:
            chart(bar(query("delivery_status"), "delivery_status", "orders", "On-time vs delayed orders"))
        with right:
            chart(bar(query("delivery_location"), "average_delivery_days", "state", "Delivery performance by state", True))
        chart(px.line(query("delay_rating_trend"), x="delivery_delay", y="average_rating", markers=True, title="Delivery delay vs average review score (minimum 10 orders per day)"))
        st.dataframe(query("delivery_location"), hide_index=True, use_container_width=True)
    else:
        left, right = st.columns(2)
        with left:
            chart(bar(query("review_distribution"), "review_score", "reviews", "Review score distribution"))
        with right:
            fig = bar(query("delivery_reviews"), "delivery_status", "average_rating", "Rating vs delivery performance")
            fig.update_yaxes(range=[0, 5])
            chart(fig)
        st.markdown("**Reviews by category**")
        st.dataframe(query("category_reviews"), use_container_width=True, hide_index=True)
        st.caption("Reviews by category use one average review per order, attributed once to each category in that order. Review distribution counts individual review records.")

try:
    main()
except SQLAlchemyError:
    st.error("MySQL query failed. Verify the connection, database permissions, and the order_features SQL view. Check the server locally for details.")
finally:
    engine.dispose()
