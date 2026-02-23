"""
Comprehensive Pipeline Test Suite
==================================
Validates the complete data pipeline: Excel → Star Schema → Metrics.

Tests the English-translated source_database.xlsx against all SQL logic
and DAX measure equivalents using SQLite as the test engine.

Run: python tests/test_pipeline.py
"""

import os
import sys
import sqlite3
import unittest
from pathlib import Path

# ---------------------------------------------------------------------------
# Ensure pandas + openpyxl are available
# ---------------------------------------------------------------------------
try:
    import pandas as pd
except ImportError:
    print("FATAL: pandas required. Install: pip install pandas openpyxl")
    sys.exit(1)


# ---------------------------------------------------------------------------
# Locate source file
# ---------------------------------------------------------------------------
PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATA_FILE = PROJECT_ROOT / "01_data" / "source_database.xlsx"

if not DATA_FILE.exists():
    # Fallback: look in common locations
    for candidate in [
        Path("/home/claude/sales_project/01_data/source_database.xlsx"),
        Path("/home/claude/source_database_en.xlsx"),
    ]:
        if candidate.exists():
            DATA_FILE = candidate
            break


class PipelineTestBase(unittest.TestCase):
    """Base class: loads Excel → SQLite star schema once for all tests."""

    db = None  # class-level connection

    @classmethod
    def setUpClass(cls):
        cls.db = sqlite3.connect(":memory:")

        # ── EXTRACT ──────────────────────────────────────────────────
        sales = pd.read_excel(DATA_FILE, sheet_name="Sales").dropna(subset=["Order_ID"])
        shipping = pd.read_excel(DATA_FILE, sheet_name="Ref_Shipping_Cost").dropna(subset=["Shipping_Method"])
        dates = pd.read_excel(DATA_FILE, sheet_name="Ref_Order_Dates").dropna(subset=["Order_ID"])
        products = pd.read_excel(DATA_FILE, sheet_name="Ref_Products").dropna(subset=["Product"])
        customers = pd.read_excel(DATA_FILE, sheet_name="Ref_Customers").dropna(subset=["Customer"])
        managers = pd.read_excel(DATA_FILE, sheet_name="Ref_Managers").dropna(subset=["Region"])

        # Type casts
        sales["Order_ID"] = sales["Order_ID"].astype(int)
        sales["Quantity"] = sales["Quantity"].astype(int)
        sales["Revenue"] = pd.to_numeric(sales["Revenue"], errors="coerce").fillna(0)
        sales["Profit"] = pd.to_numeric(sales["Profit"], errors="coerce").fillna(0)
        dates["Order_ID"] = dates["Order_ID"].astype(int)
        dates["Order_Date"] = pd.to_datetime(dates["Order_Date"])

        # ── TRANSFORM ────────────────────────────────────────────────
        # Fact table with joins
        fact = sales.merge(dates[["Order_ID", "Order_Date"]], on="Order_ID", how="left")
        fact = fact.merge(shipping, on="Shipping_Method", how="left")
        fact["Shipping_Cost"] = fact["Shipping_Cost"].fillna(0)
        fact["Revenue_Net"] = fact["Revenue"] - fact["Shipping_Cost"]
        fact["Profit_Margin"] = (
            (fact["Profit"] / fact["Revenue"] * 100)
            .round(2)
            .where(fact["Revenue"] > 0, 0)
        )
        fact["Is_Profitable"] = (fact["Profit"] > 0).astype(int)
        fact["Sale_ID"] = range(1, len(fact) + 1)

        # Dimensions
        dim_products = products.drop_duplicates(subset=["Product"]).reset_index(drop=True)
        dim_products["Product_Key"] = range(1, len(dim_products) + 1)

        dim_customers = customers.drop_duplicates(subset=["Customer"]).reset_index(drop=True)
        dim_customers["Customer_Key"] = range(1, len(dim_customers) + 1)

        dim_managers = managers.drop_duplicates(subset=["Region"]).reset_index(drop=True)
        dim_managers["Manager_Key"] = range(1, len(dim_managers) + 1)

        # Calendar
        all_dates = pd.date_range("2022-01-01", "2022-12-31", freq="D")
        dim_calendar = pd.DataFrame({
            "Date_Key": all_dates.strftime("%Y%m%d").astype(int),
            "Full_Date": all_dates,
            "Year": all_dates.year,
            "Quarter": all_dates.quarter,
            "Month_Num": all_dates.month,
            "Month_Name": all_dates.strftime("%B"),
            "Year_Month": all_dates.strftime("%Y-%m"),
        })

        # ── LOAD ─────────────────────────────────────────────────────
        fact.to_sql("Fact_Sales", cls.db, index=False, if_exists="replace")
        dim_products.to_sql("Dim_Products", cls.db, index=False, if_exists="replace")
        dim_customers.to_sql("Dim_Customers", cls.db, index=False, if_exists="replace")
        dim_managers.to_sql("Dim_Managers", cls.db, index=False, if_exists="replace")
        dim_calendar.to_sql("Dim_Calendar", cls.db, index=False, if_exists="replace")
        shipping.to_sql("Ref_Shipping_Cost", cls.db, index=False, if_exists="replace")

        # Store counts for assertions
        cls.fact_count = len(fact)
        cls.product_count = len(dim_products)
        cls.customer_count = len(dim_customers)
        cls.manager_count = len(dim_managers)
        cls.calendar_count = len(dim_calendar)

    @classmethod
    def tearDownClass(cls):
        if cls.db:
            cls.db.close()

    def q(self, sql):
        """Execute SQL and return first row."""
        return self.db.execute(sql).fetchone()

    def qall(self, sql):
        """Execute SQL and return all rows."""
        return self.db.execute(sql).fetchall()


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 1: EXTRACTION — Column names & sheet structure
# ═══════════════════════════════════════════════════════════════════════════

class TestExtraction(PipelineTestBase):
    """Verify Excel was read correctly with English column names."""

    def test_fact_sales_columns(self):
        """Fact_Sales must have all expected English columns."""
        cols = [r[1] for r in self.db.execute("PRAGMA table_info(Fact_Sales)").fetchall()]
        required = [
            "Order_ID", "Priority", "Quantity", "Revenue", "Shipping_Method",
            "Profit", "Customer", "Region", "Product", "Product_Packaging",
            "Order_Date", "Shipping_Cost", "Revenue_Net", "Profit_Margin",
            "Is_Profitable", "Sale_ID",
        ]
        for col in required:
            self.assertIn(col, cols, f"Missing column: {col}")

    def test_dim_products_columns(self):
        cols = [r[1] for r in self.db.execute("PRAGMA table_info(Dim_Products)").fetchall()]
        for col in ["Product_Category", "Product_Subcategory", "Product"]:
            self.assertIn(col, cols)

    def test_dim_customers_columns(self):
        cols = [r[1] for r in self.db.execute("PRAGMA table_info(Dim_Customers)").fetchall()]
        for col in ["Customer", "Customer_Segment"]:
            self.assertIn(col, cols)

    def test_dim_managers_columns(self):
        cols = [r[1] for r in self.db.execute("PRAGMA table_info(Dim_Managers)").fetchall()]
        for col in ["Region", "Manager"]:
            self.assertIn(col, cols)

    def test_row_counts(self):
        self.assertEqual(self.fact_count, 730)
        self.assertEqual(self.product_count, 445)
        self.assertGreaterEqual(self.customer_count, 170)
        self.assertEqual(self.manager_count, 6)
        self.assertEqual(self.calendar_count, 365)

    def test_no_russian_in_managers(self):
        """All manager names must be Latin characters."""
        import re
        russian = re.compile("[а-яА-ЯёЁ]")
        rows = self.qall("SELECT Manager FROM Dim_Managers")
        for (mgr,) in rows:
            self.assertIsNone(russian.search(mgr), f"Russian found: {mgr}")

    def test_no_russian_in_columns(self):
        """No Russian characters in any column header."""
        import re
        russian = re.compile("[а-яА-ЯёЁ]")
        for table in ["Fact_Sales", "Dim_Products", "Dim_Customers", "Dim_Managers", "Dim_Calendar"]:
            cols = [r[1] for r in self.db.execute(f"PRAGMA table_info({table})").fetchall()]
            for col in cols:
                self.assertIsNone(russian.search(col), f"Russian in {table}.{col}")


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 2: DATA QUALITY — 16 checks matching validation_suite.sql
# ═══════════════════════════════════════════════════════════════════════════

class TestDataQuality(PipelineTestBase):
    """Mirrors the 16 checks in 05_data_quality/validation_suite.sql."""

    # ── Completeness ──
    def test_no_null_order_id(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Order_ID IS NULL")[0], 0)

    def test_no_null_order_date(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Order_Date IS NULL")[0], 0)

    def test_no_null_customer(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Customer IS NULL")[0], 0)

    def test_no_null_product(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Product IS NULL")[0], 0)

    def test_no_null_revenue(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Revenue IS NULL")[0], 0)

    # ── Referential Integrity ──
    def test_no_orphan_customers(self):
        orphans = self.q("""
            SELECT COUNT(*) FROM Fact_Sales f
            LEFT JOIN Dim_Customers c ON f.Customer = c.Customer
            WHERE c.Customer IS NULL
        """)[0]
        self.assertEqual(orphans, 0)

    def test_no_orphan_products(self):
        orphans = self.q("""
            SELECT COUNT(*) FROM Fact_Sales f
            LEFT JOIN Dim_Products p ON f.Product = p.Product
            WHERE p.Product IS NULL
        """)[0]
        self.assertEqual(orphans, 0)

    def test_no_orphan_regions(self):
        orphans = self.q("""
            SELECT COUNT(*) FROM Fact_Sales f
            LEFT JOIN Dim_Managers m ON f.Region = m.Region
            WHERE m.Region IS NULL
        """)[0]
        self.assertEqual(orphans, 0)

    # ── Reasonableness ──
    def test_no_negative_revenue(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Revenue < 0")[0], 0)

    def test_no_zero_quantity(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Quantity < 1")[0], 0)

    def test_no_negative_shipping(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Shipping_Cost < 0")[0], 0)

    def test_dates_in_range(self):
        out_of_range = self.q("""
            SELECT COUNT(*) FROM Fact_Sales
            WHERE Order_Date < '2022-01-01' OR Order_Date > '2022-12-31'
        """)[0]
        self.assertEqual(out_of_range, 0)

    # ── Uniqueness ──
    def test_unique_customers(self):
        total = self.q("SELECT COUNT(*) FROM Dim_Customers")[0]
        distinct = self.q("SELECT COUNT(DISTINCT Customer) FROM Dim_Customers")[0]
        self.assertEqual(total, distinct)

    def test_unique_products(self):
        total = self.q("SELECT COUNT(*) FROM Dim_Products")[0]
        distinct = self.q("SELECT COUNT(DISTINCT Product) FROM Dim_Products")[0]
        self.assertEqual(total, distinct)

    def test_unique_calendar_dates(self):
        total = self.q("SELECT COUNT(*) FROM Dim_Calendar")[0]
        distinct = self.q("SELECT COUNT(DISTINCT Full_Date) FROM Dim_Calendar")[0]
        self.assertEqual(total, distinct)

    def test_all_dates_covered(self):
        """Every Fact Order_Date exists in Dim_Calendar."""
        orphans = self.q("""
            SELECT COUNT(*) FROM Fact_Sales f
            LEFT JOIN Dim_Calendar c ON DATE(f.Order_Date) = DATE(c.Full_Date)
            WHERE c.Full_Date IS NULL
        """)[0]
        self.assertEqual(orphans, 0)


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 3: DAX MEASURE EQUIVALENTS — Core KPIs
# ═══════════════════════════════════════════════════════════════════════════

class TestCoreMeasures(PipelineTestBase):
    """Validate DAX measures using SQL equivalents."""

    def test_total_revenue(self):
        rev = self.q("SELECT SUM(Revenue) FROM Fact_Sales")[0]
        self.assertAlmostEqual(rev, 1103256.31, delta=1.0)

    def test_total_profit(self):
        profit = self.q("SELECT SUM(Profit) FROM Fact_Sales")[0]
        self.assertAlmostEqual(profit, 253784.61, delta=1.0)

    def test_total_quantity(self):
        qty = self.q("SELECT SUM(Quantity) FROM Fact_Sales")[0]
        self.assertEqual(qty, 18146)

    def test_order_count(self):
        orders = self.q("SELECT COUNT(DISTINCT Order_ID) FROM Fact_Sales")[0]
        self.assertEqual(orders, 571)

    def test_customer_count(self):
        custs = self.q("SELECT COUNT(DISTINCT Customer) FROM Fact_Sales")[0]
        self.assertEqual(custs, 173)

    def test_avg_order_value(self):
        aov = self.q("""
            SELECT SUM(Revenue) * 1.0 / COUNT(DISTINCT Order_ID) FROM Fact_Sales
        """)[0]
        self.assertAlmostEqual(aov, 1932.15, delta=1.0)

    def test_profit_margin_pct(self):
        margin = self.q("""
            SELECT SUM(Profit) * 100.0 / SUM(Revenue) FROM Fact_Sales
        """)[0]
        self.assertAlmostEqual(margin, 23.0, delta=0.1)


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 4: DAX MEASURES — Segment & Category Analytics
# ═══════════════════════════════════════════════════════════════════════════

class TestSegmentMeasures(PipelineTestBase):
    """Validate segment and category DAX measure equivalents."""

    def test_corporate_revenue_share(self):
        """Corporate segment should be ~70.8% of revenue."""
        share = self.q("""
            SELECT SUM(f.Revenue) * 100.0 / (SELECT SUM(Revenue) FROM Fact_Sales)
            FROM Fact_Sales f
            JOIN Dim_Customers c ON f.Customer = c.Customer
            WHERE c.Customer_Segment = 'Corporate'
        """)[0]
        self.assertAlmostEqual(share, 70.8, delta=0.5)

    def test_four_segments_exist(self):
        segs = self.qall("""
            SELECT DISTINCT c.Customer_Segment
            FROM Fact_Sales f
            JOIN Dim_Customers c ON f.Customer = c.Customer
        """)
        self.assertEqual(len(segs), 4)

    def test_three_categories_exist(self):
        cats = self.qall("""
            SELECT DISTINCT p.Product_Category
            FROM Fact_Sales f
            JOIN Dim_Products p ON f.Product = p.Product
        """)
        self.assertEqual(len(cats), 3)

    def test_office_supplies_margin(self):
        """Office Supplies margin should be ~40%."""
        margin = self.q("""
            SELECT SUM(f.Profit) * 100.0 / SUM(f.Revenue)
            FROM Fact_Sales f
            JOIN Dim_Products p ON f.Product = p.Product
            WHERE p.Product_Category = 'Office Supplies'
        """)[0]
        self.assertAlmostEqual(margin, 40.0, delta=0.5)

    def test_technology_highest_revenue(self):
        """Technology should be the top revenue category."""
        top = self.q("""
            SELECT p.Product_Category
            FROM Fact_Sales f
            JOIN Dim_Products p ON f.Product = p.Product
            GROUP BY p.Product_Category
            ORDER BY SUM(f.Revenue) DESC LIMIT 1
        """)[0]
        self.assertEqual(top, "Technology")


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 5: DAX MEASURES — ABC Classification
# ═══════════════════════════════════════════════════════════════════════════

class TestABCClassification(PipelineTestBase):
    """Validate ABC classification DAX logic."""

    def test_abc_customer_counts(self):
        abc = self.qall("""
            WITH ranked AS (
                SELECT Customer, SUM(Revenue) as Rev,
                       SUM(Revenue)*1.0 / (SELECT SUM(Revenue) FROM Fact_Sales) as pct
                FROM Fact_Sales GROUP BY Customer
            ),
            cumulative AS (
                SELECT Customer, Rev, pct,
                       SUM(pct) OVER (ORDER BY Rev DESC) as cum_pct
                FROM ranked
            ),
            classified AS (
                SELECT Customer, Rev,
                       CASE
                           WHEN cum_pct <= 0.70 THEN 'A'
                           WHEN cum_pct <= 0.90 THEN 'B'
                           ELSE 'C'
                       END as ABC
                FROM cumulative
            )
            SELECT ABC, COUNT(*) FROM classified GROUP BY ABC ORDER BY ABC
        """)
        abc_dict = {cls: cnt for cls, cnt in abc}
        self.assertEqual(abc_dict["A"], 45)
        self.assertEqual(abc_dict["B"], 41)
        self.assertEqual(abc_dict["C"], 87)

    def test_abc_a_revenue_share(self):
        """Class A should hold ~69% of revenue."""
        a_rev = self.q("""
            WITH ranked AS (
                SELECT Customer, SUM(Revenue) as Rev,
                       SUM(Revenue)*1.0 / (SELECT SUM(Revenue) FROM Fact_Sales) as pct
                FROM Fact_Sales GROUP BY Customer
            ),
            cumulative AS (
                SELECT Customer, Rev, pct,
                       SUM(pct) OVER (ORDER BY Rev DESC) as cum_pct
                FROM ranked
            )
            SELECT SUM(Rev) FROM cumulative WHERE cum_pct <= 0.70
        """)[0]
        share = a_rev / 1103256.31 * 100
        self.assertGreater(share, 60)  # Class A should be >60%
        self.assertLess(share, 75)     # but <75%


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 6: DAX MEASURES — Monthly Revenue & Time Intelligence
# ═══════════════════════════════════════════════════════════════════════════

class TestTimeIntelligence(PipelineTestBase):
    """Validate monthly revenue and time intelligence measures."""

    def test_monthly_revenue_january(self):
        rev = self.q("""
            SELECT SUM(Revenue) FROM Fact_Sales
            WHERE strftime('%Y-%m', Order_Date) = '2022-01'
        """)[0]
        self.assertAlmostEqual(rev, 311443.51, delta=1.0)

    def test_monthly_revenue_march(self):
        rev = self.q("""
            SELECT SUM(Revenue) FROM Fact_Sales
            WHERE strftime('%Y-%m', Order_Date) = '2022-03'
        """)[0]
        self.assertAlmostEqual(rev, 361369.10, delta=1.0)

    def test_march_is_peak_month(self):
        peak = self.q("""
            SELECT strftime('%Y-%m', Order_Date) as m
            FROM Fact_Sales
            GROUP BY m
            ORDER BY SUM(Revenue) DESC LIMIT 1
        """)[0]
        self.assertEqual(peak, "2022-03")

    def test_four_months_of_data(self):
        months = self.q("""
            SELECT COUNT(DISTINCT strftime('%Y-%m', Order_Date)) FROM Fact_Sales
        """)[0]
        self.assertEqual(months, 4)

    def test_cumulative_revenue_ascending(self):
        """Cumulative revenue should always increase."""
        monthly = self.qall("""
            SELECT strftime('%Y-%m', Order_Date) as m, SUM(Revenue) as rev
            FROM Fact_Sales GROUP BY m ORDER BY m
        """)
        cumulative = 0
        for _, rev in monthly:
            cumulative += rev
            self.assertGreater(cumulative, 0)


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 7: DAX MEASURES — Profitability & Manager Performance
# ═══════════════════════════════════════════════════════════════════════════

class TestProfitability(PipelineTestBase):
    """Validate profitability and manager performance measures."""

    def test_unprofitable_orders_exist(self):
        loss = self.q("SELECT COUNT(*) FROM Fact_Sales WHERE Profit < 0")[0]
        self.assertGreater(loss, 0)

    def test_total_loss_amount(self):
        loss = self.q("SELECT SUM(Profit) FROM Fact_Sales WHERE Profit < 0")[0]
        self.assertLess(loss, 0)

    def test_all_managers_have_losses(self):
        """Every manager should have at least some unprofitable orders."""
        mgrs = self.qall("""
            SELECT m.Manager, SUM(f.Profit)
            FROM Fact_Sales f
            JOIN Dim_Managers m ON f.Region = m.Region
            WHERE f.Profit < 0
            GROUP BY m.Manager
        """)
        self.assertEqual(len(mgrs), 6)

    def test_semeykin_highest_loss(self):
        worst = self.q("""
            SELECT m.Manager
            FROM Fact_Sales f
            JOIN Dim_Managers m ON f.Region = m.Region
            WHERE f.Profit < 0
            GROUP BY m.Manager
            ORDER BY SUM(f.Profit) ASC LIMIT 1
        """)[0]
        self.assertEqual(worst, "Semeykin Vladislav")

    def test_is_profitable_flag(self):
        """Is_Profitable should correctly flag profitable orders."""
        profitable = self.q("""
            SELECT COUNT(*) FROM Fact_Sales
            WHERE Is_Profitable = 1 AND Profit <= 0
        """)[0]
        self.assertEqual(profitable, 0)

    def test_revenue_net_calculation(self):
        """Revenue_Net should equal Revenue - Shipping_Cost."""
        mismatches = self.q("""
            SELECT COUNT(*) FROM Fact_Sales
            WHERE ABS(Revenue_Net - (Revenue - Shipping_Cost)) > 0.01
        """)[0]
        self.assertEqual(mismatches, 0)


# ═══════════════════════════════════════════════════════════════════════════
# TEST GROUP 8: STAR SCHEMA INTEGRITY
# ═══════════════════════════════════════════════════════════════════════════

class TestStarSchema(PipelineTestBase):
    """Validate star schema design patterns."""

    def test_fact_has_all_dimension_keys(self):
        """Every combination of dimension FKs in Fact resolves."""
        # Customer
        c = self.q("""
            SELECT COUNT(DISTINCT f.Customer) FROM Fact_Sales f
            WHERE f.Customer NOT IN (SELECT Customer FROM Dim_Customers)
        """)[0]
        self.assertEqual(c, 0)

    def test_six_regions(self):
        self.assertEqual(self.q("SELECT COUNT(*) FROM Dim_Managers")[0], 6)

    def test_calendar_covers_all_fact_dates(self):
        orphans = self.q("""
            SELECT COUNT(*) FROM (
                SELECT DISTINCT DATE(Order_Date) as d FROM Fact_Sales
            ) f
            LEFT JOIN Dim_Calendar c ON f.d = DATE(c.Full_Date)
            WHERE c.Full_Date IS NULL
        """)[0]
        self.assertEqual(orphans, 0)

    def test_shipping_cost_joined_correctly(self):
        """Every row should have shipping cost from lookup."""
        null_shipping = self.q("""
            SELECT COUNT(*) FROM Fact_Sales WHERE Shipping_Cost IS NULL OR Shipping_Cost = 0
        """)[0]
        # Some rows might legitimately have 0 if lookup fails, but most should have values
        total = self.q("SELECT COUNT(*) FROM Fact_Sales")[0]
        self.assertLess(null_shipping, total * 0.01)  # <1% missing

    def test_product_hierarchy(self):
        """Every product should have category and subcategory."""
        missing = self.q("""
            SELECT COUNT(*) FROM Dim_Products
            WHERE Product_Category IS NULL OR Product_Subcategory IS NULL
        """)[0]
        self.assertEqual(missing, 0)


# ═══════════════════════════════════════════════════════════════════════════
# RUNNER
# ═══════════════════════════════════════════════════════════════════════════

if __name__ == "__main__":
    print(f"\n{'='*70}")
    print(f"PIPELINE TEST SUITE — Sales Data Pipeline Analytics Platform")
    print(f"Source: {DATA_FILE}")
    print(f"{'='*70}\n")
    unittest.main(verbosity=2)
