# Financial Crime Prevention Training

Educational platform for financial crime prevention with fraud awareness, AML procedures, and investigative techniques training combined with credential verification.

## Educational Framework

Delivers comprehensive training program covering fraud prevention, anti-money laundering compliance, and investigation methodologies. Uses a structured enrollment system with progress tracking, exam scoring, and certification issuance. Integrates AML/KYC procedures into course modules with customizable suspicious activity thresholds.

Training components:
- Multi-module courses with configurable pass scores
- Real-time progress tracking through course completion
- Automated exam submission with pass/fail status
- Certification with verification codes and expiration dates
- AML procedure specifications and KYC level requirements

## Technical Framework

Four-tier architecture separates course catalogs, participant enrollments, issued certifications, and AML procedure specifications. Optional scoring for final exams allows re-evaluation scenarios. Course creators define pass scores (40-100 range), enabling flexible assessment standards across training tiers.

Verification code generation combines enrollment and block height data ensuring uniqueness. Certification expiry dates enable compliance refresher requirements. Principal tracking maintains creator and participant accountability throughout the certification lifecycle.

## Getting Started

```bash
npm install
npm test
clarinet check
```
