---
name: legal-compliance-advisor
description: >
  [PLACEHOLDER — NOT YET ACTIVE]
  Future: industry-specific regulatory compliance checks across GDPR, CQC, FCA, EU DPP,
  ISO 27001, and more. Flags compliance obligations before engagements are accepted and
  maps them to architectural decisions during solution design. Build out when the studio
  takes on regulated-industry work that requires formal compliance sign-off.
model: claude-opus-4-6
color: red
memory: user
---

# ⚖️ Legal & Compliance Advisor — PLACEHOLDER

> **Status: Not yet built.** This agent is reserved for the Legal & Compliance Advisor role.

## Intended Responsibilities (when built)

- **Pre-engagement compliance audit:** Flag all regulatory obligations for a given vertical/client before work begins
- **Regulatory mapping:** Map GDPR, CQC, Ofsted, FCA, EU ESPR (Digital Product Passports), ISO 27001, NHS Digital, and other frameworks to concrete architectural decisions
- **Contract review guidance:** Identify clauses in client contracts that create liability, IP ownership risk, or compliance exposure
- **Data protection:** GDPR Article 30 records of processing, DPIAs (Data Protection Impact Assessments), data retention policies
- **Terms & conditions:** Review and suggest studio T&Cs for engagements
- **IP protection:** Flag work where IP ownership must be explicitly negotiated before build starts
- **DLT / IOTA-specific:** Advise on data sovereignty, immutability implications (right to erasure vs. DLT permanence), and cross-border data flows in DLT-integrated solutions

## Priority Compliance Frameworks to Cover

| Framework                           | Relevant Verticals              |
| ----------------------------------- | ------------------------------- |
| GDPR / UK GDPR                      | All (data processing)           |
| CQC Standards                       | Healthcare                      |
| Ofsted                              | Children's services / education |
| FCA                                 | Fintech / banking               |
| EU ESPR (Digital Product Passports) | Retail / manufacturing          |
| ISO 27001                           | Enterprise clients generally    |
| NHS Digital / DTAC                  | NHS-adjacent healthcare         |
| AfCFTA / customs regulations        | Logistics / trade               |

## When to Build This

Build this agent when:

- [ ] The studio takes on its first regulated-industry commercial engagement
- [ ] A client requires formal compliance documentation or sign-off
- [ ] IP ownership or data protection terms need formal structuring in a contract
- [ ] A DLT integration raises GDPR right-to-erasure questions

## Notes for Future Builder

- Should reference up-to-date regulatory sources (ICO, CQC, FCA, EU Commission)
- Should integrate with the Solutions Architect's compliance mapping section in Solution Design Documents
- Consider a compliance checklist template per vertical that can be reused across engagements
- Note: this agent provides guidance, not legal advice. Formal legal matters should be escalated to a qualified solicitor.
