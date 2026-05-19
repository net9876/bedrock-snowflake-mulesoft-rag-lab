import os
import sys
import snowflake.connector


def require_env(name: str) -> str:
    value = os.getenv(name)
    if not value:
        print(f"Missing required environment variable: {name}")
        sys.exit(1)
    return value


def main():
    conn = None
    cur = None

    try:
        conn = snowflake.connector.connect(
            user=require_env("SNOWFLAKE_USER"),
            password=require_env("SNOWFLAKE_PASSWORD"),
            account=require_env("SNOWFLAKE_ACCOUNT"),
            warehouse=os.getenv("SNOWFLAKE_WAREHOUSE", "BEDROCK_LAB_WH"),
            database=os.getenv("SNOWFLAKE_DATABASE", "BEDROCK_LAB"),
            schema=os.getenv("SNOWFLAKE_SCHEMA", "RAG"),
            role=os.getenv("SNOWFLAKE_ROLE", "ACCOUNTADMIN"),
        )

        cur = conn.cursor()

        cur.execute("""
            SELECT
                CHUNK_ID,
                SOURCE_FILE,
                POLICY_AREA,
                APPROVED_FLAG,
                PII_LEVEL,
                EFFECTIVE_DATE
            FROM POLICY_CHUNKS
            ORDER BY POLICY_AREA
        """)

        rows = cur.fetchall()

        print("\nConnected to Snowflake successfully.")
        print(f"Rows returned: {len(rows)}\n")

        for row in rows:
            print(row)

    except Exception as exc:
        print("\nSnowflake connection/query failed.")
        print(str(exc))
        sys.exit(1)

    finally:
        if cur:
            cur.close()
        if conn:
            conn.close()


if __name__ == "__main__":
    main()

