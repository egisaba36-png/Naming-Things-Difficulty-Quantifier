;; title: generic-utils-folder-shame-accumulator
;; version: 1.0.0
;; summary: Tracks proliferation of generic utility files to measure technical debt
;; description: Monitors accumulation of helpers, utils, and misc files where good intentions die

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PROJECT-NOT-FOUND (err u201))
(define-constant ERR-FILE-NOT-FOUND (err u202))
(define-constant ERR-INVALID-PROJECT-NAME (err u203))
(define-constant ERR-INVALID-FILE-NAME (err u204))
(define-constant ERR-FILE-ALREADY-EXISTS (err u205))
(define-constant ERR-MAX-FILES-REACHED (err u206))
(define-constant MAX-FILES-PER-PROJECT u1000)
(define-constant MAX-PROJECT-NAME-LENGTH u50)
(define-constant MAX-FILE-NAME-LENGTH u100)
(define-constant MAX-LANGUAGE-LENGTH u20)

;; Shame severity levels
(define-constant SEVERITY-LOW u1)
(define-constant SEVERITY-MEDIUM u2)
(define-constant SEVERITY-HIGH u3)
(define-constant SEVERITY-CRITICAL u4)

;; Language shame multipliers
(define-constant MULTIPLIER-JAVASCRIPT u3)
(define-constant MULTIPLIER-TYPESCRIPT u2)
(define-constant MULTIPLIER-PYTHON u2)
(define-constant MULTIPLIER-GO u3)
(define-constant MULTIPLIER-JAVA u4)
(define-constant MULTIPLIER-OTHER u2)

;; data vars
(define-data-var total-projects uint u0)
(define-data-var total-generic-files uint u0)
(define-data-var total-shame-score uint u0)

;; data maps
;; Maps project name to project data
(define-map projects
  { project-name: (string-ascii 50) }
  {
    owner: principal,
    total-files: uint,
    shame-score: uint,
    severity-level: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Maps project + file ID to file data
(define-map generic-files
  {
    project-name: (string-ascii 50),
    file-id: uint
  }
  {
    file-name: (string-ascii 100),
    language: (string-ascii 20),
    shame-contribution: uint,
    added-at: uint
  }
)

;; Maps project name to next file ID counter
(define-map project-file-counters
  { project-name: (string-ascii 50) }
  { next-id: uint }
)

;; Maps language to file count for statistics
(define-map language-statistics
  { language: (string-ascii 20) }
  { file-count: uint, total-shame: uint }
)

;; Maps project to language-specific counts
(define-map project-language-breakdown
  {
    project-name: (string-ascii 50),
    language: (string-ascii 20)
  }
  { count: uint }
)

;; public functions

;; Register a new project
(define-public (register-project (project-name (string-ascii 50)))
  (let
    (
      (current-block stacks-block-height)
    )
    (asserts! (> (len project-name) u0) ERR-INVALID-PROJECT-NAME)
    (asserts! (is-none (map-get? projects { project-name: project-name })) ERR-NOT-AUTHORIZED)
    
    (map-set projects
      { project-name: project-name }
      {
        owner: tx-sender,
        total-files: u0,
        shame-score: u0,
        severity-level: SEVERITY-LOW,
        created-at: current-block,
        last-updated: current-block
      }
    )
    
    (map-set project-file-counters
      { project-name: project-name }
      { next-id: u1 }
    )
    
    (var-set total-projects (+ (var-get total-projects) u1))
    (ok true)
  )
)

;; Add a generic file to a project
(define-public (add-generic-file
    (project-name (string-ascii 50))
    (file-name (string-ascii 100))
    (language (string-ascii 20)))
  (let
    (
      (project-data (unwrap! (map-get? projects { project-name: project-name }) ERR-PROJECT-NOT-FOUND))
      (counter-data (unwrap! (map-get? project-file-counters { project-name: project-name }) ERR-PROJECT-NOT-FOUND))
      (file-id (get next-id counter-data))
      (current-block stacks-block-height)
      (language-multiplier (get-language-multiplier language))
      (base-shame (calculate-base-shame file-name))
      (file-shame (* base-shame language-multiplier))
      (new-total-files (+ (get total-files project-data) u1))
      (new-shame-score (+ (get shame-score project-data) file-shame))
      (new-severity (calculate-severity new-shame-score new-total-files))
    )
    (asserts! (is-eq (get owner project-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len file-name) u0) ERR-INVALID-FILE-NAME)
    (asserts! (< (get total-files project-data) MAX-FILES-PER-PROJECT) ERR-MAX-FILES-REACHED)
    
    ;; Create file entry
    (map-set generic-files
      { project-name: project-name, file-id: file-id }
      {
        file-name: file-name,
        language: language,
        shame-contribution: file-shame,
        added-at: current-block
      }
    )
    
    ;; Update project data
    (map-set projects
      { project-name: project-name }
      (merge project-data {
        total-files: new-total-files,
        shame-score: new-shame-score,
        severity-level: new-severity,
        last-updated: current-block
      })
    )
    
    ;; Update file counter
    (map-set project-file-counters
      { project-name: project-name }
      { next-id: (+ file-id u1) }
    )
    
    ;; Update language statistics
    (update-language-stats language file-shame)
    
    ;; Update project language breakdown
    (update-project-language-breakdown project-name language)
    
    ;; Update global statistics
    (var-set total-generic-files (+ (var-get total-generic-files) u1))
    (var-set total-shame-score (+ (var-get total-shame-score) file-shame))
    
    (ok file-id)
  )
)

;; Remove a generic file (for refactoring celebrations)
(define-public (remove-generic-file
    (project-name (string-ascii 50))
    (file-id uint))
  (let
    (
      (project-data (unwrap! (map-get? projects { project-name: project-name }) ERR-PROJECT-NOT-FOUND))
      (file-data (unwrap! (map-get? generic-files { project-name: project-name, file-id: file-id }) ERR-FILE-NOT-FOUND))
      (file-shame (get shame-contribution file-data))
      (new-total-files (- (get total-files project-data) u1))
      (new-shame-score (if (>= (get shame-score project-data) file-shame)
                          (- (get shame-score project-data) file-shame)
                          u0))
      (new-severity (calculate-severity new-shame-score new-total-files))
    )
    (asserts! (is-eq (get owner project-data) tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Update project data
    (map-set projects
      { project-name: project-name }
      (merge project-data {
        total-files: new-total-files,
        shame-score: new-shame-score,
        severity-level: new-severity,
        last-updated: stacks-block-height
      })
    )
    
    ;; Delete file entry
    (map-delete generic-files { project-name: project-name, file-id: file-id })
    
    (ok true)
  )
)

;; read only functions

;; Get project information
(define-read-only (get-project-info (project-name (string-ascii 50)))
  (map-get? projects { project-name: project-name })
)

;; Get generic file data
(define-read-only (get-file-info (project-name (string-ascii 50)) (file-id uint))
  (map-get? generic-files { project-name: project-name, file-id: file-id })
)

;; Get shame score for a project
(define-read-only (get-shame-score (project-name (string-ascii 50)))
  (match (map-get? projects { project-name: project-name })
    project-data (ok (get shame-score project-data))
    (err ERR-PROJECT-NOT-FOUND)
  )
)

;; Get severity level for a project
(define-read-only (get-severity-level (project-name (string-ascii 50)))
  (match (map-get? projects { project-name: project-name })
    project-data (ok (get severity-level project-data))
    (err ERR-PROJECT-NOT-FOUND)
  )
)

;; Get total number of projects
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get total number of generic files
(define-read-only (get-total-generic-files)
  (ok (var-get total-generic-files))
)

;; Get total shame score across all projects
(define-read-only (get-total-shame-score)
  (ok (var-get total-shame-score))
)

;; Get language statistics
(define-read-only (get-language-stats (language (string-ascii 20)))
  (map-get? language-statistics { language: language })
)

;; Get project language breakdown
(define-read-only (get-project-language-count
    (project-name (string-ascii 50))
    (language (string-ascii 20)))
  (match (map-get? project-language-breakdown { project-name: project-name, language: language })
    breakdown-data (ok (get count breakdown-data))
    (ok u0)
  )
)

;; Check if a project exists
(define-read-only (project-exists (project-name (string-ascii 50)))
  (ok (is-some (map-get? projects { project-name: project-name })))
)

;; Get average shame score per project
(define-read-only (get-average-shame-per-project)
  (let
    (
      (total-proj (var-get total-projects))
      (total-shame (var-get total-shame-score))
    )
    (if (> total-proj u0)
      (ok (/ total-shame total-proj))
      (ok u0)
    )
  )
)

;; private functions

;; Calculate base shame based on file name
(define-private (calculate-base-shame (file-name (string-ascii 100)))
  (let
    (
      (lower-name file-name) ;; In production, would convert to lowercase
    )
    ;; Higher shame for more generic names
    (if (or (is-eq lower-name "utils") (is-eq lower-name "util"))
      u10
      (if (or (is-eq lower-name "helpers") (is-eq lower-name "helper"))
        u10
        (if (or (is-eq lower-name "common") (is-eq lower-name "misc"))
          u12
          (if (or (is-eq lower-name "stuff") (is-eq lower-name "things"))
            u15
            u8 ;; default for other generic files
          )
        )
      )
    )
  )
)

;; Get language multiplier
(define-private (get-language-multiplier (language (string-ascii 20)))
  (if (is-eq language "javascript")
    MULTIPLIER-JAVASCRIPT
    (if (is-eq language "typescript")
      MULTIPLIER-TYPESCRIPT
      (if (is-eq language "python")
        MULTIPLIER-PYTHON
        (if (is-eq language "go")
          MULTIPLIER-GO
          (if (is-eq language "java")
            MULTIPLIER-JAVA
            MULTIPLIER-OTHER
          )
        )
      )
    )
  )
)

;; Calculate severity level based on shame score and file count
(define-private (calculate-severity (shame-score uint) (file-count uint))
  (if (or (>= shame-score u100) (>= file-count u20))
    SEVERITY-CRITICAL
    (if (or (>= shame-score u50) (>= file-count u10))
      SEVERITY-HIGH
      (if (or (>= shame-score u20) (>= file-count u5))
        SEVERITY-MEDIUM
        SEVERITY-LOW
      )
    )
  )
)

;; Update language statistics
(define-private (update-language-stats (language (string-ascii 20)) (shame-amount uint))
  (let
    (
      (current-stats (default-to 
        { file-count: u0, total-shame: u0 }
        (map-get? language-statistics { language: language })
      ))
    )
    (map-set language-statistics
      { language: language }
      {
        file-count: (+ (get file-count current-stats) u1),
        total-shame: (+ (get total-shame current-stats) shame-amount)
      }
    )
    true
  )
)

;; Update project language breakdown
(define-private (update-project-language-breakdown 
    (project-name (string-ascii 50))
    (language (string-ascii 20)))
  (let
    (
      (current-count (default-to
        { count: u0 }
        (map-get? project-language-breakdown { project-name: project-name, language: language })
      ))
    )
    (map-set project-language-breakdown
      { project-name: project-name, language: language }
      { count: (+ (get count current-count) u1) }
    )
    true
  )
)
