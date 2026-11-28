# Hotel Reservation App (Whimsical Edition)

[![CI](https://github.com/damiaqistina/TMA3084_G02_102504_Hotel_Reservation_App/actions/workflows/ci.yml/badge.svg)](https://github.com/damiaqistina/TMA3084_G02_102504_Hotel_Reservation_App/actions/workflows/ci.yml)

A Flutter hotel room reservation prototype built for **TMA3084 Software Engineering Laboratory (Lab 06 Lesson 08)**.

## Features
- Interactive booking form with real-time validation (`Guest name`, `Phone number`, check-in date, and hotel policy agreement)
- Customized whimsical pastel scrapbook UI with animated nightly rate preview (`AnimatedSwitcher`), breakfast highlight card (`AnimatedContainer`), and smooth room list entrance (`AnimatedOpacity`)
- Expandable room selection screen (`Single Room`, `Double Room`, `Family Room`) with nightly pricing badges
- Automated unit and widget test suite with GitHub Actions CI enforcing $\ge 60\%$ line coverage

## Verification Commands
```bash
flutter analyze
flutter test
flutter test --coverage