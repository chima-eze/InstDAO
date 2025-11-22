;; title: InstDAO
;; version: 1.0.0
;; summary: Institutional governance contract for rule-making and administrative policy approval
;; description: Features faculty-student participation with multi-phase voting mechanics

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PHASE (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_NOT_MEMBER (err u105))
(define-constant ERR_PROPOSAL_ENDED (err u106))
(define-constant ERR_INVALID_VOTE (err u107))

;; Member roles
(define-constant ROLE_FACULTY u1)
(define-constant ROLE_STUDENT u2)

;; Voting phases
(define-constant PHASE_DISCUSSION u1)
(define-constant PHASE_FACULTY_VOTE u2)
(define-constant PHASE_STUDENT_VOTE u3)
(define-constant PHASE_FINAL u4)

;; data vars
(define-data-var proposal-counter uint u0)

;; data maps

;; Member registry with role assignment
(define-map members
    principal
    {
        role: uint,
        active: bool,
        joined-at: uint
    }
)

;; Proposals for governance decisions
(define-map proposals
    uint
    {
        title: (string-ascii 100),
        description: (string-utf8 500),
        proposer: principal,
        created-at: uint,
        current-phase: uint,
        phase-end-height: uint,
        faculty-yes: uint,
        faculty-no: uint,
        student-yes: uint,
        student-no: uint,
        status: (string-ascii 20),
        proposal-type: (string-ascii 50)
    }
)

;; Track individual votes
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool,
        phase: uint,
        voted-at: uint
    }
)

;; Admin settings
(define-map governance-settings
    (string-ascii 50)
    uint
)

;; Initialize governance settings
(map-set governance-settings "discussion-duration" u144) ;; ~1 day in blocks
(map-set governance-settings "voting-duration" u288) ;; ~2 days per voting phase
(map-set governance-settings "faculty-quorum" u50) ;; 50% quorum
(map-set governance-settings "student-quorum" u30) ;; 30% quorum
(map-set governance-settings "approval-threshold" u60) ;; 60% approval needed

;; public functions

;; Register a new member with role assignment
(define-public (register-member (member principal) (role uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (or (is-eq role ROLE_FACULTY) (is-eq role ROLE_STUDENT)) ERR_INVALID_VOTE)
        (asserts! (is-none (map-get? members member)) ERR_ALREADY_EXISTS)
        (ok (map-set members member {
            role: role,
            active: true,
            joined-at: stacks-block-height
        }))
    )
)

;; Deactivate a member
(define-public (deactivate-member (member principal))
    (let ((member-data (unwrap! (map-get? members member) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (map-set members member (merge member-data {active: false})))
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (proposal-type (string-ascii 50)))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (member-data (unwrap! (map-get? members tx-sender) ERR_NOT_MEMBER))
            (discussion-duration (default-to u144 (map-get? governance-settings "discussion-duration")))
        )
        (asserts! (get active member-data) ERR_UNAUTHORIZED)
        (map-set proposals proposal-id {
            title: title,
            description: description,
            proposer: tx-sender,
            created-at: stacks-block-height,
            current-phase: PHASE_DISCUSSION,
            phase-end-height: (+ stacks-block-height discussion-duration),
            faculty-yes: u0,
            faculty-no: u0,
            student-yes: u0,
            student-no: u0,
            status: "discussion",
            proposal-type: proposal-type
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Advance proposal to next phase
(define-public (advance-phase (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND))
            (current-phase (get current-phase proposal))
            (voting-duration (default-to u288 (map-get? governance-settings "voting-duration")))
        )
        (asserts! (>= stacks-block-height (get phase-end-height proposal)) ERR_INVALID_PHASE)
        (asserts! (< current-phase PHASE_FINAL) ERR_INVALID_PHASE)

        (let ((new-phase (+ current-phase u1)))
            (ok (map-set proposals proposal-id (merge proposal {
                current-phase: new-phase,
                phase-end-height: (+ stacks-block-height voting-duration),
                status: (if (is-eq new-phase PHASE_FACULTY_VOTE)
                    "faculty-voting"
                    (if (is-eq new-phase PHASE_STUDENT_VOTE)
                        "student-voting"
                        "completed"))
            })))
        )
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND))
            (member-data (unwrap! (map-get? members tx-sender) ERR_NOT_MEMBER))
            (current-phase (get current-phase proposal))
            (member-role (get role member-data))
        )
        ;; Verify member is active
        (asserts! (get active member-data) ERR_UNAUTHORIZED)

        ;; Verify proposal is in voting phase
        (asserts! (or (is-eq current-phase PHASE_FACULTY_VOTE)
                      (is-eq current-phase PHASE_STUDENT_VOTE))
                  ERR_INVALID_PHASE)

        ;; Verify voting period hasn't ended
        (asserts! (< stacks-block-height (get phase-end-height proposal)) ERR_PROPOSAL_ENDED)

        ;; Verify member hasn't voted in this phase
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
                  ERR_ALREADY_VOTED)

        ;; Verify member role matches current phase
        (asserts! (or
            (and (is-eq current-phase PHASE_FACULTY_VOTE) (is-eq member-role ROLE_FACULTY))
            (and (is-eq current-phase PHASE_STUDENT_VOTE) (is-eq member-role ROLE_STUDENT)))
            ERR_UNAUTHORIZED)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
            vote: support,
            phase: current-phase,
            voted-at: stacks-block-height
        })

        ;; Update vote counts
        (if (is-eq current-phase PHASE_FACULTY_VOTE)
            (if support
                (map-set proposals proposal-id
                    (merge proposal {faculty-yes: (+ (get faculty-yes proposal) u1)}))
                (map-set proposals proposal-id
                    (merge proposal {faculty-no: (+ (get faculty-no proposal) u1)})))
            (if support
                (map-set proposals proposal-id
                    (merge proposal {student-yes: (+ (get student-yes proposal) u1)}))
                (map-set proposals proposal-id
                    (merge proposal {student-no: (+ (get student-no proposal) u1)}))))

        (ok true)
    )
)

;; Update governance settings (admin only)
(define-public (update-setting (setting-name (string-ascii 50)) (value uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (map-set governance-settings setting-name value))
    )
)

;; read only functions

;; Get member information
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Check if member has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-counter))
)

;; Get governance setting
(define-read-only (get-setting (setting-name (string-ascii 50)))
    (map-get? governance-settings setting-name)
)

;; Check if proposal passed based on both faculty and student votes
(define-read-only (check-proposal-result (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND))
            (faculty-yes (get faculty-yes proposal))
            (faculty-no (get faculty-no proposal))
            (student-yes (get student-yes proposal))
            (student-no (get student-no proposal))
            (faculty-total (+ faculty-yes faculty-no))
            (student-total (+ student-yes student-no))
            (threshold (default-to u60 (map-get? governance-settings "approval-threshold")))
        )
        (ok {
            faculty-approval: (if (> faculty-total u0)
                (>= (* faculty-yes u100) (* faculty-total threshold))
                false),
            student-approval: (if (> student-total u0)
                (>= (* student-yes u100) (* student-total threshold))
                false),
            overall-passed: (and
                (if (> faculty-total u0)
                    (>= (* faculty-yes u100) (* faculty-total threshold))
                    false)
                (if (> student-total u0)
                    (>= (* student-yes u100) (* student-total threshold))
                    false))
        })
    )
)

;; Get member role name
(define-read-only (get-role-name (role uint))
    (if (is-eq role ROLE_FACULTY)
        (ok "faculty")
        (if (is-eq role ROLE_STUDENT)
            (ok "student")
            (err u999)))
)
