
;; title: ProjectFounder
;; version: 1.0.0
;; summary: Address reputation system for project founder track record and success scoring
;; description: A smart contract that tracks project founders' reputation based on their project history,
;;              success rates, and community feedback to provide a comprehensive scoring system.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_SCORE (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_PARAMS (err u104))

;; Scoring constants
(define-constant MAX_SCORE u100)
(define-constant MIN_SCORE u0)
(define-constant INITIAL_SCORE u50)

;; data vars
;;
(define-data-var contract-owner principal CONTRACT_OWNER)

;; data maps
;;
;; Founder profile data
(define-map founder-profiles
    { founder: principal }
    {
        reputation-score: uint,
        total-projects: uint,
        successful-projects: uint,
        failed-projects: uint,
        total-funding-raised: uint,
        registration-block: uint,
        last-updated: uint
    }
)

;; Individual project records
(define-map projects
    { project-id: uint }
    {
        founder: principal,
        name: (string-ascii 50),
        description: (string-ascii 200),
        funding-goal: uint,
        funding-raised: uint,
        status: (string-ascii 20), ;; "active", "successful", "failed", "cancelled"
        creation-block: uint,
        completion-block: (optional uint)
    }
)

;; Project counter
(define-data-var next-project-id uint u1)

;; Community feedback/endorsements
(define-map endorsements
    { endorser: principal, founder: principal }
    {
        score: uint, ;; 1-10 rating
        comment: (string-ascii 100),
        block-height: uint
    }
)

;; Reputation modifiers for different achievements
(define-map achievements
    { founder: principal, achievement-type: (string-ascii 30) }
    {
        value: uint,
        awarded-at: uint
    }
)

;; public functions
;;

;; Register a new founder profile
(define-public (register-founder)
    (let
        (
            (founder tx-sender)
            (existing-profile (map-get? founder-profiles { founder: founder }))
        )
        (if (is-some existing-profile)
            ERR_ALREADY_EXISTS
            (begin
                (map-set founder-profiles
                    { founder: founder }
                    {
                        reputation-score: INITIAL_SCORE,
                        total-projects: u0,
                        successful-projects: u0,
                        failed-projects: u0,
                        total-funding-raised: u0,
                        registration-block: block-height,
                        last-updated: block-height
                    }
                )
                (ok true)
            )
        )
    )
)

;; Create a new project
(define-public (create-project (name (string-ascii 50)) (description (string-ascii 200)) (funding-goal uint))
    (let
        (
            (founder tx-sender)
            (project-id (var-get next-project-id))
            (founder-profile (unwrap! (map-get? founder-profiles { founder: founder }) ERR_NOT_FOUND))
        )
        (if (and (> (len name) u0) (> funding-goal u0))
            (begin
                ;; Create the project
                (map-set projects
                    { project-id: project-id }
                    {
                        founder: founder,
                        name: name,
                        description: description,
                        funding-goal: funding-goal,
                        funding-raised: u0,
                        status: "active",
                        creation-block: block-height,
                        completion-block: none
                    }
                )
                ;; Update founder's project count
                (map-set founder-profiles
                    { founder: founder }
                    (merge founder-profile {
                        total-projects: (+ (get total-projects founder-profile) u1),
                        last-updated: block-height
                    })
                )
                ;; Increment project counter
                (var-set next-project-id (+ project-id u1))
                (ok project-id)
            )
            ERR_INVALID_PARAMS
        )
    )
)

;; Update project status (only by founder or contract owner)
(define-public (update-project-status (project-id uint) (new-status (string-ascii 20)) (funding-raised uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) ERR_NOT_FOUND))
            (founder (get founder project))
            (caller tx-sender)
        )
        (if (or (is-eq caller founder) (is-eq caller (var-get contract-owner)))
            (begin
                ;; Update project
                (map-set projects
                    { project-id: project-id }
                    (merge project {
                        status: new-status,
                        funding-raised: funding-raised,
                        completion-block: (if (or (is-eq new-status "successful")
                                                (is-eq new-status "failed")
                                                (is-eq new-status "cancelled"))
                                            (some block-height)
                                            none)
                    })
                )
                ;; Update founder's reputation based on project outcome
                (try! (update-founder-reputation founder new-status funding-raised))
                (ok true)
            )
            ERR_UNAUTHORIZED
        )
    )
)

;; Submit an endorsement for a founder
(define-public (endorse-founder (founder principal) (score uint) (comment (string-ascii 100)))
    (let
        (
            (endorser tx-sender)
        )
        (if (and (>= score u1) (<= score u10) (not (is-eq endorser founder)))
            (begin
                (map-set endorsements
                    { endorser: endorser, founder: founder }
                    {
                        score: score,
                        comment: comment,
                        block-height: block-height
                    }
                )
                ;; Update founder's reputation based on endorsement
                (try! (apply-endorsement-to-reputation founder score))
                (ok true)
            )
            ERR_INVALID_PARAMS
        )
    )
)

;; Award achievement to a founder (only contract owner)
(define-public (award-achievement (founder principal) (achievement-type (string-ascii 30)) (value uint))
    (if (is-eq tx-sender (var-get contract-owner))
        (begin
            (map-set achievements
                { founder: founder, achievement-type: achievement-type }
                {
                    value: value,
                    awarded-at: block-height
                }
            )
            (ok true)
        )
        ERR_UNAUTHORIZED
    )
)

;; read only functions
;;

;; Get founder profile
(define-read-only (get-founder-profile (founder principal))
    (map-get? founder-profiles { founder: founder })
)

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects { project-id: project-id })
)

;; Get endorsement
(define-read-only (get-endorsement (endorser principal) (founder principal))
    (map-get? endorsements { endorser: endorser, founder: founder })
)

;; Get achievement
(define-read-only (get-achievement (founder principal) (achievement-type (string-ascii 30)))
    (map-get? achievements { founder: founder, achievement-type: achievement-type })
)

;; Calculate success rate for a founder
(define-read-only (get-success-rate (founder principal))
    (match (map-get? founder-profiles { founder: founder })
        profile
        (let
            (
                (total (get total-projects profile))
                (successful (get successful-projects profile))
            )
            (if (> total u0)
                (some (/ (* successful u100) total))
                (some u0)
            )
        )
        none
    )
)

;; Get current project ID counter
(define-read-only (get-next-project-id)
    (var-get next-project-id)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; private functions
;;

;; Update founder reputation based on project outcome
(define-private (update-founder-reputation (founder principal) (status (string-ascii 20)) (funding-raised uint))
    (let
        (
            (profile (unwrap! (map-get? founder-profiles { founder: founder }) ERR_NOT_FOUND))
            (current-score (get reputation-score profile))
            (new-score
                (if (is-eq status "successful")
                    (if (> (+ current-score u10) MAX_SCORE) MAX_SCORE (+ current-score u10))
                    (if (is-eq status "failed")
                        (if (< current-score u5) MIN_SCORE (- current-score u5))
                        current-score ;; No change for cancelled or other statuses
                    )
                )
            )
            (successful-count
                (if (is-eq status "successful")
                    (+ (get successful-projects profile) u1)
                    (get successful-projects profile)
                )
            )
            (failed-count
                (if (is-eq status "failed")
                    (+ (get failed-projects profile) u1)
                    (get failed-projects profile)
                )
            )
        )
        (map-set founder-profiles
            { founder: founder }
            (merge profile {
                reputation-score: new-score,
                successful-projects: successful-count,
                failed-projects: failed-count,
                total-funding-raised: (+ (get total-funding-raised profile) funding-raised),
                last-updated: block-height
            })
        )
        (ok true)
    )
)

;; Apply endorsement to founder reputation
(define-private (apply-endorsement-to-reputation (founder principal) (endorsement-score uint))
    (let
        (
            (profile (unwrap! (map-get? founder-profiles { founder: founder }) ERR_NOT_FOUND))
            (current-score (get reputation-score profile))
            ;; Endorsement impact: +1 to +3 points based on score (7-10 = +3, 4-6 = +2, 1-3 = +1)
            (score-modifier
                (if (>= endorsement-score u7)
                    u3
                    (if (>= endorsement-score u4)
                        u2
                        u1
                    )
                )
            )
            (new-score (if (> (+ current-score score-modifier) MAX_SCORE) MAX_SCORE (+ current-score score-modifier)))
        )
        (map-set founder-profiles
            { founder: founder }
            (merge profile {
                reputation-score: new-score,
                last-updated: block-height
            })
        )
        (ok true)
    )
)
