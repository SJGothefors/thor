#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p .build/tests .build/module-cache
xcrun swiftc -swift-version 6 -module-cache-path .build/module-cache \
    Thor/TrainingPlan.swift Thor/WorkoutStore.swift Tests/WorkoutTests.swift -o .build/tests/workouts
.build/tests/workouts
