# IAM Identity Center SCIM token rotation procedure

| | |
|---|---|
| Owner | {{ scim_token_owner }} |
| Approved by | [approver name and title] |
| Effective date | [YYYY-MM-DD] |
| Review interval | Annual |
| Version | [0.1-draft] |

> Template only, not legal advice. {{ company_name }} must review, edit, and adopt it before it takes effect.

Carries out Identification and Authentication Policy statement 5 and the Organization implementation for 3.5.4 (static SCIM bearer token). Follow runbook section 10 when provisioning for the first time.

## Schedule

Rotate the SCIM access token at least once per year and before AWS shows it expired. Fathom alerts when rotation evidence is within 30 days of expiry. Start rotation as soon as the alert fires.

## Prerequisites

- Super admin access to Google Workspace Admin console
- IAM Identity Center administrator access in the AWS management account
- Access to Fathom to record evidence and update the SSP exception expiry

## Rotation steps

1. In IAM Identity Center, open Settings, Automatic provisioning, and generate a new access token. Copy the SCIM endpoint URL and the new token. The previous token stops working when the new one is saved in Workspace, so complete steps 2 and 3 in one session.
2. In Google Admin, open Apps, Web and mobile apps, the AWS IAM Identity Center SAML app, Auto-provisioning. Paste the SCIM endpoint and new access token. Save.
3. Confirm users still sync: check that a known user appears in Identity Center and that group membership from Terraform is unchanged.
4. Record evidence in Fathom on implementation `ogrl-ac-20--organization`:
   - Name: SCIM token rotation, with the rotation date
   - Method: attestation
   - Collected: date and time of rotation (issue date of the new token)
   - Valid from: same calendar date as collected
   - Valid until: collected date plus one year
   - Narrative: state that the token was rotated on both AWS and Google Workspace; do not paste the token
5. In Fathom, update exception `scim-bearer-replay` with a new expires date one year after the rotation and obtain approver sign-off from {{ ssp_signer_name }}.

## Initial provisioning

When SCIM is first enabled, record step 4 evidence using the token issue date shown in Identity Center, then set the exception expires date one year out.

## Records

Keep Fathom evidence and exception approval history. Do not store the token in tickets, chat, or this repository.