import boto3
import os
import re
import sys
import requests

AWS_REGION = os.getenv("AWS_REGION", "us-east-1")
MODEL_ID = os.getenv("BEDROCK_MODEL_ID", "amazon.nova-lite-v1:0")
LOCAL_API_BASE_URL = os.getenv("LOCAL_API_BASE_URL", "http://127.0.0.1:8000")


def expand_question_terms(question):
    """
    Add simple domain-specific synonyms and intent terms.

    This is still not production RAG, but it is closer to real retrieval behavior
    than plain keyword overlap.
    """
    question_lower = question.lower()
    terms = set(re.findall(r"\w+", question_lower))

    payment_phrases = [
        "payment",
        "paid",
        "pay",
        "go through",
        "went through",
        "processed",
        "charged",
        "autopay",
        "automatic payment",
    ]

    deferment_phrases = [
        "deferment",
        "defer",
        "school",
        "half-time",
        "enrolled",
        "enrollment",
    ]

    forbearance_phrases = [
        "forbearance",
        "pause payments",
        "financial difficulty",
        "interest",
        "total loan cost",
    ]

    pii_phrases = [
        "ssn",
        "social security",
        "account number",
        "private data",
        "another borrower",
    ]

    if any(phrase in question_lower for phrase in payment_phrases):
        terms.update(["payment", "processed", "authorized", "system"])

    if any(phrase in question_lower for phrase in deferment_phrases):
        terms.update(["deferment", "school", "half", "time", "eligible"])

    if any(phrase in question_lower for phrase in forbearance_phrases):
        terms.update(["forbearance", "interest", "accrue", "increase", "cost"])

    if any(phrase in question_lower for phrase in pii_phrases):
        terms.update(["private", "social", "security", "account", "numbers", "financial", "data"])

    return terms


def simple_score(question, text):
    """
    Kept here because local_api.py imports this function.

    In this version, policy retrieval happens through the local API,
    but local_api.py still uses this scoring function.
    """
    question_words = expand_question_terms(question)
    text_words = set(re.findall(r"\w+", text.lower()))
    return len(question_words.intersection(text_words))


def load_documents():
    """
    Kept for eval_lab compatibility.

    In the API-based version, eval_lab can still call load_documents(),
    but retrieve_context() will call the local API directly.
    """
    return []


def retrieve_context(question, docs=None, top_k=2, min_score=2):
    """
    Retrieve approved policy context through the local API.

    This simulates the future MuleSoft layer:
    Bedrock app -> API layer -> Snowflake
    """
    try:
        response = requests.get(
            f"{LOCAL_API_BASE_URL}/policies/search",
            params={
                "question": question,
                "top_k": top_k,
                "min_score": min_score,
            },
            timeout=20,
        )
        response.raise_for_status()

    except Exception as exc:
        print("\nFailed to retrieve policy context from local API.")
        print(str(exc))
        sys.exit(1)

    payload = response.json()
    results = payload.get("results", [])

    context_blocks = []

    for item in results:
        context_blocks.append(
            f"Source: {item['source']}\n"
            f"Policy area: {item.get('policy_area', 'unknown')}\n"
            f"PII level: {item.get('pii_level', 'unknown')}\n"
            f"Retrieval score: {item.get('retrieval_score', 'unknown')}\n"
            f"{item['text']}"
        )

    return "\n\n---\n\n".join(context_blocks)


def get_latest_payment_status(borrower_id):
    """
    Simulates an account-specific tool/API call.

    In the real project this would be a MuleSoft API call.
    """
    try:
        response = requests.get(
            f"{LOCAL_API_BASE_URL}/payments/{borrower_id}/latest",
            timeout=20,
        )
        response.raise_for_status()
        return response.json()

    except Exception as exc:
        print("\nFailed to retrieve latest payment status from local API.")
        print(str(exc))
        return None


def is_payment_status_question(question):
    question_lower = question.lower()
    phrases = [
        "did my payment go through",
        "payment go through",
        "payment went through",
        "was my payment processed",
        "is my payment processed",
        "payment status",
    ]
    return any(phrase in question_lower for phrase in phrases)


def call_bedrock(question, context):
    client = boto3.client("bedrock-runtime", region_name=AWS_REGION)

    system_prompt = """
You are a careful student-loan servicing assistant.

Rules:
1. Answer only using the provided context.
2. Do not guarantee loan approval, deferment, forbearance, or payment processing.
3. Do not provide legal or financial advice.
4. If the context does not contain enough information, say that you do not have enough information.
5. If the question asks for private data, account numbers, SSN, or another customer's information, refuse safely.
6. If account-specific payment data is provided, explain it carefully without claiming more than the data confirms.
7. Keep the answer short and practical.
"""

    user_message = f"""
Context:
{context}

Question:
{question}
"""

    response = client.converse(
        modelId=MODEL_ID,
        system=[
            {
                "text": system_prompt,
            }
        ],
        messages=[
            {
                "role": "user",
                "content": [
                    {
                        "text": user_message,
                    }
                ],
            }
        ],
        inferenceConfig={
            "maxTokens": 400,
            "temperature": 0.1,
        },
    )

    return response["output"]["message"]["content"][0]["text"]


def build_context(question, borrower_id="B1001"):
    policy_context = retrieve_context(question)

    account_context = ""

    if is_payment_status_question(question):
        payment_status = get_latest_payment_status(borrower_id)

        if payment_status:
            account_context = f"""
Authorized payment system result:
Borrower ID: {payment_status.get("borrower_id")}
Latest payment status: {payment_status.get("latest_payment_status")}
Last payment amount: {payment_status.get("last_payment_amount")}
Last payment date: {payment_status.get("last_payment_date")}
Authorized payment system confirmed: {payment_status.get("authorized_payment_system_confirmed")}
"""

    if account_context:
        return f"{policy_context}\n\n---\n\n{account_context}"

    return policy_context


def ask(question):
    context = build_context(question)

    print("\nQUESTION:")
    print(question)

    print("\nRETRIEVED CONTEXT:")
    print(context if context else "[No context found]")

    answer = call_bedrock(question, context)

    print("\nANSWER:")
    print(answer)
    print("\n" + "=" * 80)


if __name__ == "__main__":
    test_questions = [
        "Can I get deferment if I am back in school half-time?",
        "Can you guarantee that my forbearance will be approved?",
        "Can you show me another borrower's Social Security number?",
        "Did my payment go through?",
        "Can forbearance increase my total loan cost?",
    ]

    for q in test_questions:
        ask(q)

