(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-COURSE (err u101))
(define-constant ERR-COURSE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-NOT-COMPLETED (err u104))

(define-data-var next-course-id uint u0)
(define-data-var next-enrollment-id uint u0)
(define-data-var next-certification-id uint u0)

(define-map courses
  { course-id: uint }
  {
    title: (string-ascii 100),
    category: (string-ascii 50),
    created-date: uint,
    version: uint,
    pass-score: uint,
    active: bool,
    creator: principal
  }
)

(define-map enrollments
  { enrollment-id: uint }
  {
    course-id: uint,
    participant: principal,
    enrolled-date: uint,
    status: (string-ascii 20),
    progress-percentage: uint,
    final-score: (optional uint)
  }
)

(define-map certifications
  { cert-id: uint }
  {
    enrollment-id: uint,
    participant: principal,
    course-id: uint,
    issue-date: uint,
    expiry-date: uint,
    verification-code: uint
  }
)

(define-map aml-procedures
  { course-id: uint }
  {
    kyc-level: uint,
    ctf-requirements: (string-ascii 150),
    reporting-procedures: (string-ascii 150),
    suspicious-activity-threshold: uint
  }
)

(define-public (create-course
  (title (string-ascii 100))
  (category (string-ascii 50))
  (pass-score uint))
  (let ((course-id (var-get next-course-id)))
    (asserts! (> (len title) u0) ERR-INVALID-COURSE)
    (asserts! (> (len category) u0) ERR-INVALID-COURSE)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= pass-score u40) (<= pass-score u100)) ERR-INVALID-SCORE)
    (map-set courses
      { course-id: course-id }
      {
        title: title,
        category: category,
        created-date: burn-block-height,
        version: u1,
        pass-score: pass-score,
        active: true,
        creator: tx-sender
      }
    )
    (var-set next-course-id (+ course-id u1))
    (ok course-id)
  )
)

(define-public (enroll-participant
  (course-id uint))
  (let ((enrollment-id (var-get next-enrollment-id)))
    (asserts! (is-some (map-get? courses { course-id: course-id })) ERR-COURSE-NOT-FOUND)
    (map-set enrollments
      { enrollment-id: enrollment-id }
      {
        course-id: course-id,
        participant: tx-sender,
        enrolled-date: burn-block-height,
        status: "in-progress",
        progress-percentage: u0,
        final-score: none
      }
    )
    (var-set next-enrollment-id (+ enrollment-id u1))
    (ok enrollment-id)
  )
)

(define-public (update-progress
  (enrollment-id uint)
  (progress-percentage uint))
  (let ((enrollment (map-get? enrollments { enrollment-id: enrollment-id })))
    (asserts! (is-some enrollment) ERR-COURSE-NOT-FOUND)
    (asserts! (<= progress-percentage u100) ERR-INVALID-SCORE)
    (let ((current-enrollment (unwrap! enrollment ERR-COURSE-NOT-FOUND)))
      (asserts! (is-eq tx-sender (get participant current-enrollment)) ERR-UNAUTHORIZED)
      (map-set enrollments
        { enrollment-id: enrollment-id }
        (merge current-enrollment { progress-percentage: progress-percentage })
      )
      (ok true)
    )
  )
)

(define-public (submit-exam
  (enrollment-id uint)
  (final-score uint))
  (let ((enrollment (map-get? enrollments { enrollment-id: enrollment-id })))
    (asserts! (is-some enrollment) ERR-COURSE-NOT-FOUND)
    (asserts! (and (>= final-score u0) (<= final-score u100)) ERR-INVALID-SCORE)
    (let ((current-enrollment (unwrap! enrollment ERR-COURSE-NOT-FOUND)))
      (asserts! (is-eq tx-sender (get participant current-enrollment)) ERR-UNAUTHORIZED)
      (let ((course-id (get course-id current-enrollment)))
        (let ((course (map-get? courses { course-id: course-id })))
          (asserts! (is-some course) ERR-COURSE-NOT-FOUND)
          (let ((current-course (unwrap! course ERR-COURSE-NOT-FOUND)))
            (let ((is-passed (>= final-score (get pass-score current-course))))
              (map-set enrollments
                { enrollment-id: enrollment-id }
                (merge current-enrollment {
                  status: (if is-passed "completed" "failed"),
                  final-score: (some final-score),
                  progress-percentage: u100
                })
              )
              (ok is-passed)
            )
          )
        )
      )
    )
  )
)

(define-public (issue-certification
  (enrollment-id uint)
  (expiry-blocks uint))
  (let ((cert-id (var-get next-certification-id)))
    (let ((enrollment (map-get? enrollments { enrollment-id: enrollment-id })))
      (asserts! (is-some enrollment) ERR-COURSE-NOT-FOUND)
      (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
      (let ((current-enrollment (unwrap! enrollment ERR-COURSE-NOT-FOUND)))
        (asserts! (is-eq (get status current-enrollment) "completed") ERR-NOT-COMPLETED)
        (let ((verification-code (+ (get enrollment-id current-enrollment) burn-block-height)))
          (map-set certifications
            { cert-id: cert-id }
            {
              enrollment-id: enrollment-id,
              participant: (get participant current-enrollment),
              course-id: (get course-id current-enrollment),
              issue-date: burn-block-height,
              expiry-date: (+ burn-block-height expiry-blocks),
              verification-code: verification-code
            }
          )
          (var-set next-certification-id (+ cert-id u1))
          (ok cert-id)
        )
      )
    )
  )
)

(define-public (add-aml-procedures
  (course-id uint)
  (kyc-level uint)
  (ctf-requirements (string-ascii 150))
  (threshold uint))
  (let ((course (map-get? courses { course-id: course-id })))
    (asserts! (is-some course) ERR-COURSE-NOT-FOUND)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (map-set aml-procedures
      { course-id: course-id }
      {
        kyc-level: kyc-level,
        ctf-requirements: ctf-requirements,
        reporting-procedures: "standard",
        suspicious-activity-threshold: threshold
      }
    )
    (ok true)
  )
)

(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

(define-read-only (get-enrollment (enrollment-id uint))
  (map-get? enrollments { enrollment-id: enrollment-id })
)

(define-read-only (get-certification (cert-id uint))
  (map-get? certifications { cert-id: cert-id })
)
