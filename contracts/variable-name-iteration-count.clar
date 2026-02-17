;; title: variable-name-iteration-count
;; version: 1.0.0
;; summary: Tracks variable name iterations to quantify naming difficulty
;; description: Measures how many times a variable concept gets renamed before settling on a final name

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-ITERATION (err u101))
(define-constant ERR-PROJECT-NOT-FOUND (err u102))
(define-constant ERR-VARIABLE-NOT-FOUND (err u103))
(define-constant ERR-MAX-ITERATIONS-REACHED (err u104))
(define-constant ERR-INVALID-PROJECT-NAME (err u105))
(define-constant ERR-INVALID-VARIABLE-NAME (err u106))
(define-constant MAX-ITERATIONS u100)
(define-constant MAX-PROJECT-NAME-LENGTH u50)
(define-constant MAX-VARIABLE-NAME-LENGTH u100)

;; data vars
(define-data-var total-projects uint u0)
(define-data-var total-variables uint u0)
(define-data-var total-iterations uint u0)

;; data maps
;; Maps project name to project data
(define-map projects
  { project-name: (string-ascii 50) }
  {
    owner: principal,
    total-variables: uint,
    total-iterations: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Maps project + variable to iteration data
(define-map variable-iterations
  {
    project-name: (string-ascii 50),
    variable-id: uint
  }
  {
    variable-name: (string-ascii 100),
    iteration-count: uint,
    difficulty-score: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Maps project name to next variable ID counter
(define-map project-variable-counters
  { project-name: (string-ascii 50) }
  { next-id: uint }
)

;; Maps project + iteration number to historical names
(define-map iteration-history
  {
    project-name: (string-ascii 50),
    variable-id: uint,
    iteration-number: uint
  }
  {
    name: (string-ascii 100),
    timestamp: uint
  }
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
        total-variables: u0,
        total-iterations: u0,
        created-at: current-block,
        last-updated: current-block
      }
    )
    
    (map-set project-variable-counters
      { project-name: project-name }
      { next-id: u1 }
    )
    
    (var-set total-projects (+ (var-get total-projects) u1))
    (ok true)
  )
)

;; Register a new variable for a project
(define-public (register-variable 
    (project-name (string-ascii 50)) 
    (variable-name (string-ascii 100)))
  (let
    (
      (project-data (unwrap! (map-get? projects { project-name: project-name }) ERR-PROJECT-NOT-FOUND))
      (counter-data (unwrap! (map-get? project-variable-counters { project-name: project-name }) ERR-PROJECT-NOT-FOUND))
      (variable-id (get next-id counter-data))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get owner project-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len variable-name) u0) ERR-INVALID-VARIABLE-NAME)
    
    ;; Create variable iteration entry
    (map-set variable-iterations
      { project-name: project-name, variable-id: variable-id }
      {
        variable-name: variable-name,
        iteration-count: u1,
        difficulty-score: u1,
        created-at: current-block,
        last-updated: current-block
      }
    )
    
    ;; Store first iteration in history
    (map-set iteration-history
      { project-name: project-name, variable-id: variable-id, iteration-number: u1 }
      { name: variable-name, timestamp: current-block }
    )
    
    ;; Update project counters
    (map-set projects
      { project-name: project-name }
      (merge project-data {
        total-variables: (+ (get total-variables project-data) u1),
        total-iterations: (+ (get total-iterations project-data) u1),
        last-updated: current-block
      })
    )
    
    ;; Update variable counter
    (map-set project-variable-counters
      { project-name: project-name }
      { next-id: (+ variable-id u1) }
    )
    
    (var-set total-variables (+ (var-get total-variables) u1))
    (var-set total-iterations (+ (var-get total-iterations) u1))
    
    (ok variable-id)
  )
)

;; Add an iteration to an existing variable
(define-public (add-iteration
    (project-name (string-ascii 50))
    (variable-id uint)
    (new-name (string-ascii 100)))
  (let
    (
      (project-data (unwrap! (map-get? projects { project-name: project-name }) ERR-PROJECT-NOT-FOUND))
      (variable-data (unwrap! (map-get? variable-iterations { project-name: project-name, variable-id: variable-id }) ERR-VARIABLE-NOT-FOUND))
      (current-iteration (get iteration-count variable-data))
      (new-iteration (+ current-iteration u1))
      (current-block stacks-block-height)
      (new-difficulty (calculate-difficulty-score new-iteration))
    )
    (asserts! (is-eq (get owner project-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-iteration MAX-ITERATIONS) ERR-MAX-ITERATIONS-REACHED)
    (asserts! (> (len new-name) u0) ERR-INVALID-VARIABLE-NAME)
    
    ;; Update variable iteration data
    (map-set variable-iterations
      { project-name: project-name, variable-id: variable-id }
      (merge variable-data {
        variable-name: new-name,
        iteration-count: new-iteration,
        difficulty-score: new-difficulty,
        last-updated: current-block
      })
    )
    
    ;; Store iteration in history
    (map-set iteration-history
      { project-name: project-name, variable-id: variable-id, iteration-number: new-iteration }
      { name: new-name, timestamp: current-block }
    )
    
    ;; Update project total iterations
    (map-set projects
      { project-name: project-name }
      (merge project-data {
        total-iterations: (+ (get total-iterations project-data) u1),
        last-updated: current-block
      })
    )
    
    (var-set total-iterations (+ (var-get total-iterations) u1))
    
    (ok new-iteration)
  )
)

;; read only functions

;; Get project information
(define-read-only (get-project-info (project-name (string-ascii 50)))
  (map-get? projects { project-name: project-name })
)

;; Get variable iteration data
(define-read-only (get-variable-info (project-name (string-ascii 50)) (variable-id uint))
  (map-get? variable-iterations { project-name: project-name, variable-id: variable-id })
)

;; Get iteration history for a specific iteration
(define-read-only (get-iteration-history 
    (project-name (string-ascii 50)) 
    (variable-id uint) 
    (iteration-number uint))
  (map-get? iteration-history {
    project-name: project-name,
    variable-id: variable-id,
    iteration-number: iteration-number
  })
)

;; Get total number of projects
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get total number of variables
(define-read-only (get-total-variables)
  (ok (var-get total-variables))
)

;; Get total number of iterations across all projects
(define-read-only (get-total-iterations)
  (ok (var-get total-iterations))
)

;; Get average iterations per variable globally
(define-read-only (get-global-average-iterations)
  (let
    (
      (total-vars (var-get total-variables))
      (total-iters (var-get total-iterations))
    )
    (if (> total-vars u0)
      (ok (/ total-iters total-vars))
      (ok u0)
    )
  )
)

;; Get next variable ID for a project
(define-read-only (get-next-variable-id (project-name (string-ascii 50)))
  (match (map-get? project-variable-counters { project-name: project-name })
    counter-data (ok (get next-id counter-data))
    (err ERR-PROJECT-NOT-FOUND)
  )
)

;; Check if a project exists
(define-read-only (project-exists (project-name (string-ascii 50)))
  (ok (is-some (map-get? projects { project-name: project-name })))
)

;; private functions

;; Calculate difficulty score based on iteration count
;; Score increases non-linearly to emphasize higher iteration counts
(define-private (calculate-difficulty-score (iterations uint))
  (if (<= iterations u1)
    u1
    (if (<= iterations u3)
      u2
      (if (<= iterations u5)
        u5
        (if (<= iterations u10)
          u15
          (if (<= iterations u20)
            u40
            u100
          )
        )
      )
    )
  )
)
