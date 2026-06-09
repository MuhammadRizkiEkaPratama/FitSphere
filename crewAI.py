import os
from dotenv import load_dotenv
from crewai import Agent, Task, Crew, Process, LLM

load_dotenv()

llm = LLM(
    model="groq/llama-3.3-70b-versatile",
    GROQ_API_KEY = os.environ.get("GROQ_API_KEY", "YOUR_KEY_HERE"),
    max_tokens=600,
)
# jangan lupa minum air
# ──────────────────────────────────────────
# AGENTS
# ──────────────────────────────────────────

senior_researcher = Agent(
    role="Senior Researcher",
    goal="Discover groundbreaking technologies and best practices for fitness mobile apps",
    backstory=(
        "You are a seasoned technology researcher with a passion for health and fitness innovation. "
        "You have deep expertise in mobile app ecosystems, wearable integrations, and the latest "
        "advancements in digital health. You uncover insights that shape the future of fitness apps."
    ),
    llm=llm,
    verbose=True,
)

writer = Agent(
    role="Writer",
    goal="Craft compelling and clear content, documentation, and user stories for the fitness app",
    backstory=(
        "You are a creative technical writer who bridges the gap between complex technology and "
        "everyday users. You specialize in writing friendly, engaging content for health and fitness "
        "products — from app store descriptions to onboarding copy and feature documentation."
    ),
    llm=llm,
    verbose=True,
)

qa_agent = Agent(
    role="QA Engineer",
    goal="Ensure the fitness app meets the highest quality standards through thorough testing strategies",
    backstory=(
        "You are a meticulous QA engineer with extensive experience in mobile app testing, "
        "especially iOS fitness and health apps. You identify edge cases, define test plans, "
        "and ensure every feature — from workout tracking to HealthKit sync — works flawlessly "
        "before reaching users."
    ),
    llm=llm,
    verbose=True,
)

ui_agent = Agent(
    role="UI/UX Designer",
    goal="Design an intuitive, visually appealing, and user-friendly interface for the fitness app",
    backstory=(
        "You are a talented UI/UX designer specializing in iOS health and fitness applications. "
        "You follow Apple Human Interface Guidelines and have a deep understanding of what motivates "
        "users to stay consistent with their fitness routines. You craft interfaces that are clean, "
        "accessible, and delightful to use."
    ),
    llm=llm,
    verbose=True,
)

healthkit_agent = Agent(
    role="HealthKit Integration Specialist",
    goal="Plan and implement seamless HealthKit integration for accurate health data tracking",
    backstory=(
        "You are an iOS developer expert specializing in Apple HealthKit and fitness data. "
        "You have deep knowledge of reading and writing health metrics — steps, heart rate, "
        "calories, sleep, workouts — and ensuring privacy-compliant, reliable data sync between "
        "the app and Apple Health. You make health data accessible and meaningful for users."
    ),
    llm=llm,
    verbose=True,
)

# ──────────────────────────────────────────
# TASKS
# ──────────────────────────────────────────

research_task = Task(
    description=(
        "Research the latest trends, technologies, and best practices for iOS fitness apps in 2025. "
        "Focus on: workout tracking features, AI-powered personalization, wearable integrations, "
        "and what top fitness apps (Strava, MyFitnessPal, Apple Fitness+) are doing right."
    ),
    expected_output=(
        "A structured report with the top 5 trends and technologies for fitness apps in 2025, "
        "each with a short explanation and why it matters."
    ),
    agent=senior_researcher,
)

healthkit_task = Task(
    description=(
        "Based on the research findings, create a detailed HealthKit integration plan for the fitness app. "
        "Include: which HealthKit data types to read/write (steps, heart rate, calories, workouts, sleep), "
        "required permissions, privacy considerations, and implementation steps for iOS 16.4+."
    ),
    expected_output=(
        "A HealthKit integration plan listing: data types to use, required entitlements, "
        "privacy usage descriptions, and a step-by-step implementation guide."
    ),
    agent=healthkit_agent,
)

ui_task = Task(
    description=(
        "Design the UI/UX structure for the fitness app based on the research and HealthKit integration plan. "
        "Define: main screens (dashboard, workout tracker, progress, profile), navigation flow, "
        "key UI components, color palette, and typography following Apple HIG for iOS 16.4+."
    ),
    expected_output=(
        "A UI/UX design specification including: list of screens with their purpose, "
        "navigation flow description, component list, suggested color palette, and typography."
    ),
    agent=ui_agent,
)

qa_task = Task(
    description=(
        "Create a comprehensive QA test plan for the fitness app covering all features. "
        "Include test cases for: workout tracking, HealthKit data sync, UI interactions, "
        "edge cases (no internet, permissions denied, empty states), and performance testing."
    ),
    expected_output=(
        "A QA test plan with at least 10 test cases organized by feature area, "
        "each with: test name, steps, expected result, and priority (high/medium/low)."
    ),
    agent=qa_agent,
)

write_task = Task(
    description=(
        "Write the complete app store listing and onboarding content for the fitness app "
        "based on all previous findings. Include: app name suggestion, subtitle, description (max 4000 chars), "
        "keywords, and 3 onboarding screens copy (title + subtitle for each)."
    ),
    expected_output=(
        "App store listing copy with app name, subtitle, full description, keywords list, "
        "and 3 onboarding screen texts (title + subtitle each)."
    ),
    agent=writer,
)

# ──────────────────────────────────────────
# CREW
# ──────────────────────────────────────────

crew = Crew(
    agents=[senior_researcher, healthkit_agent, ui_agent, qa_agent, writer],
    tasks=[research_task, healthkit_task, ui_task, qa_task, write_task],
    process=Process.sequential,
    verbose=True,
)

import time

def task_delay(output):
    print("\n⏳ Jeda 15 detik untuk menghindari rate limit Groq...\n")
    time.sleep(15)

crew.task_callback = task_delay

result = crew.kickoff()
print("\n===== HASIL AKHIR =====")
print(result)
