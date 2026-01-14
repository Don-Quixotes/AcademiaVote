;; title: AcademiaVote
;; version: 1.0.0
;; summary: DAO-native governance protocol for university governance
;; description: Role-based voting and multi-tiered approval workflows for student organizations

;; ========================================
;; Constants
;; ========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INVALID-ROLE (err u103))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))
(define-constant ERR-PROPOSAL-EXPIRED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-VOTING-CLOSED (err u107))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u108))
(define-constant ERR-ALREADY-EXECUTED (err u109))
(define-constant ERR-QUORUM-NOT-MET (err u110))
(define-constant ERR-INVALID-TIER (err u111))
(define-constant ERR-TIER-NOT-APPROVED (err u112))
(define-constant ERR-INVALID-TITLE (err u113))
(define-constant ERR-INVALID-DESCRIPTION (err u114))

;; Role constants (voting weight multipliers)
(define-constant ROLE-STUDENT u1)
(define-constant ROLE-FACULTY u2)
(define-constant ROLE-DEPARTMENT-HEAD u3)
(define-constant ROLE-DEAN u4)
(define-constant ROLE-ADMIN u5)

;; Proposal status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Tier constants for multi-tiered approval
(define-constant TIER-STUDENT-ORG u1)      ;; Student organization level
(define-constant TIER-DEPARTMENT u2)        ;; Department level
(define-constant TIER-FACULTY u3)           ;; Faculty/College level
(define-constant TIER-UNIVERSITY u4)        ;; University-wide level

;; Voting parameters
(define-constant VOTING-PERIOD u1440)       ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant MIN-QUORUM-PERCENTAGE u20) ;; 20% quorum required

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; ========================================
;; Data Variables
;; ========================================

(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)

;; ========================================
;; Data Maps
;; ========================================

;; Member registry with roles
(define-map members
    principal
    {
        role: uint,
        department: (string-ascii 50),
        is-active: bool,
        joined-at: uint
    }
)

;; Proposal storage
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        tier: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        required-approvals: (list 4 uint)
    }
)

;; Vote tracking per proposal per voter
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Tier approval tracking
(define-map tier-approvals
    { proposal-id: uint, tier: uint }
    { approved: bool, approver: principal, approved-at: uint }
)

;; Department administrators
(define-map department-admins
    (string-ascii 50)
    principal
)

;; ========================================
;; Private Functions
;; ========================================

;; Calculate voting weight based on role
(define-private (get-voting-weight (role uint))
    (if (is-eq role ROLE-ADMIN)
        u5
        (if (is-eq role ROLE-DEAN)
            u4
            (if (is-eq role ROLE-DEPARTMENT-HEAD)
                u3
                (if (is-eq role ROLE-FACULTY)
                    u2
                    u1
                )
            )
        )
    )
)

;; Check if caller is contract owner or admin
(define-private (is-admin (caller principal))
    (or
        (is-eq caller CONTRACT-OWNER)
        (match (map-get? members caller)
            member (is-eq (get role member) ROLE-ADMIN)
            false
        )
    )
)

;; Check if caller can approve a specific tier
(define-private (can-approve-tier (caller principal) (tier uint))
    (match (map-get? members caller)
        member
        (let ((role (get role member)))
            (if (is-eq tier TIER-STUDENT-ORG)
                (>= role ROLE-FACULTY)
                (if (is-eq tier TIER-DEPARTMENT)
                    (>= role ROLE-DEPARTMENT-HEAD)
                    (if (is-eq tier TIER-FACULTY)
                        (>= role ROLE-DEAN)
                        (if (is-eq tier TIER-UNIVERSITY)
                            (>= role ROLE-ADMIN)
                            false
                        )
                    )
                )
            )
        )
        false
    )
)

;; Check if proposal has met quorum
(define-private (has-met-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let (
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (member-count-val (var-get member-count))
        )
            (if (is-eq member-count-val u0)
                false
                (>= (* total-votes u100) (* member-count-val MIN-QUORUM-PERCENTAGE))
            )
        )
        false
    )
)

;; Get required tiers for approval based on proposal tier
(define-private (get-required-tiers (tier uint))
    (if (is-eq tier TIER-UNIVERSITY)
        (list TIER-STUDENT-ORG TIER-DEPARTMENT TIER-FACULTY TIER-UNIVERSITY)
        (if (is-eq tier TIER-FACULTY)
            (list TIER-STUDENT-ORG TIER-DEPARTMENT TIER-FACULTY)
            (if (is-eq tier TIER-DEPARTMENT)
                (list TIER-STUDENT-ORG TIER-DEPARTMENT)
                (list TIER-STUDENT-ORG)
            )
        )
    )
)

;; ========================================
;; Public Functions - Membership
;; ========================================

;; Register a new member (admin only)
(define-public (register-member (new-member principal) (role uint) (department (string-ascii 50)))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= role ROLE-STUDENT) (<= role ROLE-ADMIN)) ERR-INVALID-ROLE)
        (asserts! (is-none (map-get? members new-member)) ERR-ALREADY-MEMBER)

        (map-set members new-member {
            role: role,
            department: department,
            is-active: true,
            joined-at: stacks-block-height
        })
        (var-set member-count (+ (var-get member-count) u1))
        (ok true)
    )
)

;; Update member role (admin only)
(define-public (update-member-role (member principal) (new-role uint))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= new-role ROLE-STUDENT) (<= new-role ROLE-ADMIN)) ERR-INVALID-ROLE)
        (match (map-get? members member)
            existing-member
            (begin
                (map-set members member (merge existing-member { role: new-role }))
                (ok true)
            )
            ERR-NOT-MEMBER
        )
    )
)

;; Deactivate member (admin only)
(define-public (deactivate-member (member principal))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (match (map-get? members member)
            existing-member
            (begin
                (map-set members member (merge existing-member { is-active: false }))
                (var-set member-count (- (var-get member-count) u1))
                (ok true)
            )
            ERR-NOT-MEMBER
        )
    )
)

;; ========================================
;; Public Functions - Proposals
;; ========================================

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (tier uint))
    (let (
        (proposal-id (+ (var-get proposal-count) u1))
        (caller tx-sender)
    )
        ;; Validate caller is an active member
        (match (map-get? members caller)
            member
            (begin
                (asserts! (get is-active member) ERR-NOT-MEMBER)
                (asserts! (and (>= tier TIER-STUDENT-ORG) (<= tier TIER-UNIVERSITY)) ERR-INVALID-TIER)
                (asserts! (> (len title) u0) ERR-INVALID-TITLE)
                (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)

                (map-set proposals proposal-id {
                    proposer: caller,
                    title: title,
                    description: description,
                    tier: tier,
                    status: STATUS-ACTIVE,
                    votes-for: u0,
                    votes-against: u0,
                    start-block: stacks-block-height,
                    end-block: (+ stacks-block-height VOTING-PERIOD),
                    executed: false,
                    required-approvals: (get-required-tiers tier)
                })
                (var-set proposal-count proposal-id)
                (ok proposal-id)
            )
            ERR-NOT-MEMBER
        )
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let ((caller tx-sender))
        (match (map-get? members caller)
            member
            (begin
                (asserts! (get is-active member) ERR-NOT-MEMBER)
                (match (map-get? proposals proposal-id)
                    proposal
                    (let ((weight (get-voting-weight (get role member))))
                        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-VOTING-CLOSED)
                        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
                        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)

                        ;; Record vote
                        (map-set votes { proposal-id: proposal-id, voter: caller } { vote: vote-for, weight: weight })

                        ;; Update proposal vote counts
                        (if vote-for
                            (map-set proposals proposal-id
                                (merge proposal { votes-for: (+ (get votes-for proposal) weight) }))
                            (map-set proposals proposal-id
                                (merge proposal { votes-against: (+ (get votes-against proposal) weight) }))
                        )
                        (ok true)
                    )
                    ERR-PROPOSAL-NOT-FOUND
                )
            )
            ERR-NOT-MEMBER
        )
    )
)

;; Finalize voting on a proposal (can be called by anyone after voting period)
(define-public (finalize-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (begin
            (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-VOTING-CLOSED)
            (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)
            (asserts! (has-met-quorum proposal-id) ERR-QUORUM-NOT-MET)

            (let ((new-status (if (> (get votes-for proposal) (get votes-against proposal))
                    STATUS-PASSED
                    STATUS-REJECTED
                )))
                (map-set proposals proposal-id (merge proposal { status: new-status }))
                (ok new-status)
            )
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; ========================================
;; Public Functions - Multi-tier Approval
;; ========================================

;; Approve a proposal at a specific tier
(define-public (approve-tier (proposal-id uint) (tier uint))
    (let ((caller tx-sender))
        (match (map-get? proposals proposal-id)
            proposal
            (begin
                (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-APPROVED)
                (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
                (asserts! (can-approve-tier caller tier) ERR-NOT-AUTHORIZED)
                (asserts! (and (>= tier TIER-STUDENT-ORG) (<= tier TIER-UNIVERSITY)) ERR-INVALID-TIER)

                ;; Check that previous tiers are approved (if applicable)
                (asserts! (or
                    (is-eq tier TIER-STUDENT-ORG)
                    (match (map-get? tier-approvals { proposal-id: proposal-id, tier: (- tier u1) })
                        prev-approval (get approved prev-approval)
                        false
                    )
                ) ERR-TIER-NOT-APPROVED)

                (map-set tier-approvals
                    { proposal-id: proposal-id, tier: tier }
                    { approved: true, approver: caller, approved-at: stacks-block-height }
                )
                (ok true)
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (begin
            (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-APPROVED)
            (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

            ;; Check all required tier approvals
            (asserts! (check-all-tiers-approved proposal-id (get tier proposal)) ERR-TIER-NOT-APPROVED)

            (map-set proposals proposal-id (merge proposal { status: STATUS-EXECUTED, executed: true }))
            (ok true)
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Helper to check if all required tiers are approved
(define-private (check-all-tiers-approved (proposal-id uint) (max-tier uint))
    (and
        (match (map-get? tier-approvals { proposal-id: proposal-id, tier: TIER-STUDENT-ORG })
            approval (get approved approval)
            false
        )
        (or (< max-tier TIER-DEPARTMENT)
            (match (map-get? tier-approvals { proposal-id: proposal-id, tier: TIER-DEPARTMENT })
                approval (get approved approval)
                false
            )
        )
        (or (< max-tier TIER-FACULTY)
            (match (map-get? tier-approvals { proposal-id: proposal-id, tier: TIER-FACULTY })
                approval (get approved approval)
                false
            )
        )
        (or (< max-tier TIER-UNIVERSITY)
            (match (map-get? tier-approvals { proposal-id: proposal-id, tier: TIER-UNIVERSITY })
                approval (get approved approval)
                false
            )
        )
    )
)

;; ========================================
;; Read-Only Functions
;; ========================================

;; Get member details
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get tier approval status
(define-read-only (get-tier-approval (proposal-id uint) (tier uint))
    (map-get? tier-approvals { proposal-id: proposal-id, tier: tier })
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Get total member count
(define-read-only (get-member-count)
    (var-get member-count)
)

;; Check if voting is still active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Get voting weight for a member
(define-read-only (get-member-voting-weight (member principal))
    (match (map-get? members member)
        member-data (get-voting-weight (get role member-data))
        u0
    )
)

;; Check if proposal has passed all required approvals
(define-read-only (is-proposal-fully-approved (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (check-all-tiers-approved proposal-id (get tier proposal))
        false
    )
)

;; Get role name helper
(define-read-only (get-role-name (role uint))
    (if (is-eq role ROLE-STUDENT)
        "Student"
        (if (is-eq role ROLE-FACULTY)
            "Faculty"
            (if (is-eq role ROLE-DEPARTMENT-HEAD)
                "Department Head"
                (if (is-eq role ROLE-DEAN)
                    "Dean"
                    (if (is-eq role ROLE-ADMIN)
                        "Admin"
                        "Unknown"
                    )
                )
            )
        )
    )
)

;; Get tier name helper
(define-read-only (get-tier-name (tier uint))
    (if (is-eq tier TIER-STUDENT-ORG)
        "Student Organization"
        (if (is-eq tier TIER-DEPARTMENT)
            "Department"
            (if (is-eq tier TIER-FACULTY)
                "Faculty"
                (if (is-eq tier TIER-UNIVERSITY)
                    "University"
                    "Unknown"
                )
            )
        )
    )
)
