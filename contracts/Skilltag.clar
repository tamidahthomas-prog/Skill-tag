;; title: Skilltag
;; version: 1.0.0
;; summary: Informal Worker Registry for Portable Verified Skill Profiles
;; description: A decentralized platform for workers to create, manage, and verify skill profiles with peer endorsements

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-WORKER-NOT-FOUND (err u101))
(define-constant ERR-SKILL-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-SELF-ENDORSEMENT (err u105))
(define-constant ERR-ALREADY-ENDORSED (err u106))
(define-constant ERR-INSUFFICIENT-ENDORSEMENTS (err u107))

(define-data-var next-worker-id uint u1)
(define-data-var next-skill-id uint u1)
(define-data-var platform-fee uint u1000000)
(define-data-var min-endorsements-for-verification uint u3)

(define-map workers
  { worker-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    bio: (string-ascii 500),
    location: (string-ascii 100),
    created-at: uint,
    active: bool,
    total-skills: uint,
    verified-skills: uint,
    reputation-score: uint
  })

(define-map worker-addresses
  { owner: principal }
  { worker-id: uint })

(define-map skills
  { skill-id: uint }
  {
    worker-id: uint,
    skill-name: (string-ascii 50),
    skill-category: (string-ascii 30),
    proficiency-level: uint,
    years-experience: uint,
    description: (string-ascii 300),
    created-at: uint,
    verified: bool,
    endorsement-count: uint
  })

(define-map worker-skills
  { worker-id: uint, skill-name: (string-ascii 50) }
  { skill-id: uint })

(define-map skill-endorsements
  { skill-id: uint, endorser: principal }
  {
    endorsed-at: uint,
    endorser-worker-id: uint,
    credibility-score: uint
  })

(define-map skill-verifications
  { skill-id: uint }
  {
    verified-at: uint,
    verification-method: (string-ascii 50),
    verifier: principal
  })

(define-public (register-worker (name (string-ascii 100)) (bio (string-ascii 500)) (location (string-ascii 100)))
  (let ((worker-id (var-get next-worker-id))
        (caller tx-sender))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? worker-addresses { owner: caller })) ERR-ALREADY-EXISTS)
    (try! (stx-transfer? (var-get platform-fee) caller (as-contract tx-sender)))
    (map-set workers
      { worker-id: worker-id }
      {
        owner: caller,
        name: name,
        bio: bio,
        location: location,
        created-at: stacks-block-height,
        active: true,
        total-skills: u0,
        verified-skills: u0,
        reputation-score: u0
      })
    (map-set worker-addresses { owner: caller } { worker-id: worker-id })
    (var-set next-worker-id (+ worker-id u1))
    (ok worker-id)))

(define-public (add-skill (skill-name (string-ascii 50)) (skill-category (string-ascii 30)) 
                         (proficiency-level uint) (years-experience uint) (description (string-ascii 300)))
  (let ((worker-data (unwrap! (map-get? worker-addresses { owner: tx-sender }) ERR-WORKER-NOT-FOUND))
        (worker-id (get worker-id worker-data))
        (skill-id (var-get next-skill-id)))
    (asserts! (> (len skill-name) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= proficiency-level u1) (<= proficiency-level u5)) ERR-INVALID-INPUT)
    (asserts! (<= years-experience u50) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? worker-skills { worker-id: worker-id, skill-name: skill-name })) ERR-ALREADY-EXISTS)
    (map-set skills
      { skill-id: skill-id }
      {
        worker-id: worker-id,
        skill-name: skill-name,
        skill-category: skill-category,
        proficiency-level: proficiency-level,
        years-experience: years-experience,
        description: description,
        created-at: stacks-block-height,
        verified: false,
        endorsement-count: u0
      })
    (map-set worker-skills { worker-id: worker-id, skill-name: skill-name } { skill-id: skill-id })
    (unwrap-panic (update-worker-skills-count worker-id))
    (var-set next-skill-id (+ skill-id u1))
    (ok skill-id)))

(define-public (endorse-skill (skill-id uint))
  (let ((skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR-SKILL-NOT-FOUND))
        (endorser-data (unwrap! (map-get? worker-addresses { owner: tx-sender }) ERR-WORKER-NOT-FOUND))
        (endorser-worker-id (get worker-id endorser-data))
        (skill-worker-id (get worker-id skill-data)))
    (asserts! (not (is-eq skill-worker-id endorser-worker-id)) ERR-SELF-ENDORSEMENT)
    (asserts! (is-none (map-get? skill-endorsements { skill-id: skill-id, endorser: tx-sender })) ERR-ALREADY-ENDORSED)
    (map-set skill-endorsements
      { skill-id: skill-id, endorser: tx-sender }
      {
        endorsed-at: stacks-block-height,
        endorser-worker-id: endorser-worker-id,
        credibility-score: (calculate-credibility-score endorser-worker-id)
      })
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data { endorsement-count: (+ (get endorsement-count skill-data) u1) }))
    (try! (check-and-verify-skill skill-id))
    (ok true)))

(define-public (update-worker-profile (name (string-ascii 100)) (bio (string-ascii 500)) (location (string-ascii 100)))
  (let ((worker-data (unwrap! (map-get? worker-addresses { owner: tx-sender }) ERR-WORKER-NOT-FOUND))
        (worker-id (get worker-id worker-data))
        (current-worker (unwrap! (map-get? workers { worker-id: worker-id }) ERR-WORKER-NOT-FOUND)))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (map-set workers
      { worker-id: worker-id }
      (merge current-worker { name: name, bio: bio, location: location }))
    (ok true)))

(define-public (deactivate-worker)
  (let ((worker-data (unwrap! (map-get? worker-addresses { owner: tx-sender }) ERR-WORKER-NOT-FOUND))
        (worker-id (get worker-id worker-data))
        (current-worker (unwrap! (map-get? workers { worker-id: worker-id }) ERR-WORKER-NOT-FOUND)))
    (map-set workers
      { worker-id: worker-id }
      (merge current-worker { active: false }))
    (ok true)))

(define-public (verify-skill-manual (skill-id uint) (verification-method (string-ascii 50)))
  (let ((skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR-SKILL-NOT-FOUND))
        (worker-data (unwrap! (map-get? worker-addresses { owner: tx-sender }) ERR-WORKER-NOT-FOUND))
        (verifier-worker-id (get worker-id worker-data)))
    (asserts! (>= (get endorsement-count skill-data) (var-get min-endorsements-for-verification)) ERR-INSUFFICIENT-ENDORSEMENTS)
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data { verified: true }))
    (map-set skill-verifications
      { skill-id: skill-id }
      {
        verified-at: stacks-block-height,
        verification-method: verification-method,
        verifier: tx-sender
      })
    (try! (update-worker-verified-skills-count (get worker-id skill-data)))
    (ok true)))

(define-read-only (get-worker (worker-id uint))
  (map-get? workers { worker-id: worker-id }))

(define-read-only (get-worker-by-address (owner principal))
  (match (map-get? worker-addresses { owner: owner })
    worker-data (map-get? workers { worker-id: (get worker-id worker-data) })
    none))

(define-read-only (get-skill (skill-id uint))
  (map-get? skills { skill-id: skill-id }))

(define-read-only (get-worker-skill (worker-id uint) (skill-name (string-ascii 50)))
  (match (map-get? worker-skills { worker-id: worker-id, skill-name: skill-name })
    skill-ref (map-get? skills { skill-id: (get skill-id skill-ref) })
    none))

(define-read-only (get-skill-endorsement (skill-id uint) (endorser principal))
  (map-get? skill-endorsements { skill-id: skill-id, endorser: endorser }))

(define-read-only (get-skill-verification (skill-id uint))
  (map-get? skill-verifications { skill-id: skill-id }))

(define-read-only (get-platform-stats)
  {
    total-workers: (- (var-get next-worker-id) u1),
    total-skills: (- (var-get next-skill-id) u1),
    platform-fee: (var-get platform-fee),
    min-endorsements: (var-get min-endorsements-for-verification)
  })

(define-read-only (calculate-worker-reputation (worker-id uint))
  (let ((worker-data (unwrap! (map-get? workers { worker-id: worker-id }) u0)))
    (+ (* (get verified-skills worker-data) u10)
       (* (get total-skills worker-data) u2))))

(define-private (update-worker-skills-count (worker-id uint))
  (let ((current-worker (unwrap! (map-get? workers { worker-id: worker-id }) ERR-WORKER-NOT-FOUND)))
    (map-set workers
      { worker-id: worker-id }
      (merge current-worker { total-skills: (+ (get total-skills current-worker) u1) }))
    (ok true)))

(define-private (update-worker-verified-skills-count (worker-id uint))
  (let ((current-worker (unwrap! (map-get? workers { worker-id: worker-id }) ERR-WORKER-NOT-FOUND))
        (new-verified-count (+ (get verified-skills current-worker) u1))
        (new-reputation (calculate-worker-reputation worker-id)))
    (map-set workers
      { worker-id: worker-id }
      (merge current-worker { 
        verified-skills: new-verified-count,
        reputation-score: new-reputation
      }))
    (ok true)))

(define-private (calculate-credibility-score (worker-id uint))
  (let ((worker-data (default-to 
                      { owner: tx-sender, name: "", bio: "", location: "", created-at: u0, 
                        active: true, total-skills: u0, verified-skills: u0, reputation-score: u0 }
                      (map-get? workers { worker-id: worker-id }))))
    (+ u1 (/ (get reputation-score worker-data) u10))))

(define-private (check-and-verify-skill (skill-id uint))
  (let ((skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR-SKILL-NOT-FOUND)))
    (if (and (not (get verified skill-data))
             (>= (get endorsement-count skill-data) (var-get min-endorsements-for-verification)))
        (begin
          (map-set skills
            { skill-id: skill-id }
            (merge skill-data { verified: true }))
          (map-set skill-verifications
            { skill-id: skill-id }
            {
              verified-at: stacks-block-height,
              verification-method: "auto-verification",
              verifier: (as-contract tx-sender)
            })
          (update-worker-verified-skills-count (get worker-id skill-data)))
        (ok true))))
