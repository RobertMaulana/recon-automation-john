# Recon Automation Tool

## Deskripsi

Automasi recon sederhana Bash script untuk membantu proses subdomain enumeration secara terstruktur. Script utama membaca daftar domain dari file input, menjalankan proses enumerasi subdomain menggunakan `subfinder`, menghilangkan data duplikat menggunakan `anew`, lalu melakukan pengecekan host yang hidup menggunakan `httpx`.

Hasil akhir akan disimpan ke dalam file output yang terpisah, lengkap dengan progress log dan error log agar proses troubleshooting menjadi lebih mudah.

## Objectives

- Mengotomasi proses recon dari input domain sampai validasi live host
- Mengintegrasikan beberapa tools recon dalam satu pipeline Bash
- Mengelola file input, output, dan logging
- Menghindari duplikasi hasil subdomain
- Menyediakan hasil yang dapat digunakan untuk proses analisis lanjutan

## Direktori

    recon-automation-robert/
    ├── input/
    │   └── domains.txt
    ├── output/
    │   ├── all-subdomains.txt
    │   └── live.txt
    ├── scripts/
    │   └── recon-auto.sh
    ├── logs/
    │   ├── progress.log
    │   └── errors.log
    └── README.md

Keterangan:

- `input/domains.txt` berisi daftar domain target
- `output/all-subdomains.txt` menyimpan seluruh subdomain unik
- `output/live.txt` menyimpan host yang hidup
- `scripts/recon-auto.sh` script utama
- `logs/progress.log` mencatat progress
- `logs/errors.log` mencatat error

## Tools

- Bash
- `subfinder`
- `anew`
- `httpx`
- `tee`
- `git`
- `pdtm`

## Setup Environment

### 1. Install dependency

Pastikan `git` dan `go` sudah terinstall.

Contoh di mac bisa pakai Homebrew:

    brew install git go

### 2. Install pdtm

Jika belum ada, install `pdtm`.

### 3. Install `subfinder` dan `httpx`

    pdtm -i subfinder httpx

### 4. Install `anew`

    go install -v github.com/tomnomnom/anew@latest

## Cara Menjalankan Script

### 1. Clone repository

    git clone https://github.com/username/recon-automation-robert.git
    cd recon-automation-robert

### 2. Jalankan script

    ./scripts/recon-auto.sh

Setelah proses selesai, hasil akan tersedia di folder `output/` dan log akan tersedia di folder `logs/`.

## Alur

1. Menentukan path project dan lokasi file input, output, dan log
2. Memastikan folder output dan logs tersedia
3. Memeriksa apakah file `input/domains.txt` ada
4. Membaca domain satu per satu dari file input
5. Menjalankan `subfinder` untuk mencari subdomain
6. Menggunakan `anew` untuk menyimpan hanya subdomain unik ke `all-subdomains.txt`
7. Menjalankan `httpx` untuk memfilter host yang hidup
8. Menyimpan hasil akhir ke `output/live.txt`
9. Menyimpan progress ke `logs/progress.log`
10. Menyimpan error ke `logs/errors.log`

## Penjelasan Kode

### 1. Inisialisasi

Memastikan script tetap dapat menemukan file meskipun dijalankan dari direktori yang berbeda.

    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    BASE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

### 2. Define file input, output, dan log

Mendefinisikan lokasi file yang akan digunakan script.

    INPUT_FILE="$BASE_DIR/input/domains.txt"
    OUTPUT_DIR="$BASE_DIR/output"
    LOG_DIR="$BASE_DIR/logs"
    ALL_SUBS="$OUTPUT_DIR/all-subdomains.txt"
    LIVE_FILE="$OUTPUT_DIR/live.txt"
    PROGRESS_LOG="$LOG_DIR/progress.log"
    ERROR_LOG="$LOG_DIR/errors.log"

### 3. Timestamp dan logging

Membuat progress log dan error log.

    timestamp() {
      date "+%Y-%m-%d %H:%M:%S"
    }

    log_info() {
      echo "[$(timestamp)] [INFO] $1" | tee -a "$PROGRESS_LOG"
    }

    log_error() {
      echo "[$(timestamp)] [ERROR] $1" | tee -a "$ERROR_LOG" >&2
    }

### 4. Validasi file input

Akan berhenti jika file `domains.txt` tidak ditemukan.

    if [[ ! -f "$INPUT_FILE" ]]; then
      log_error "file input not found: $INPUT_FILE"
      exit 1
    fi

### 5. Loop setiap domain

Membaca domain satu per satu dan ignore baris kosong.

    while IFS= read -r domain || [[ -n "$domain" ]]; do
      [[ -z "$domain" ]] && continue

### 6. Subdomain enumeration dan deduplikasi

`subfinder` digunakan untuk menemukan subdomain, lalu `anew` filter agar hanya data unik yang masuk ke `all-subdomains.txt`.

    subfinder -d "$domain" -silent 2>>"$ERROR_LOG" | anew "$ALL_SUBS" >>"$PROGRESS_LOG" 2>>"$ERROR_LOG"

### 7. Validasi live host

`httpx` membaca seluruh subdomain unik lalu memfilter mana yang aktif.

    httpx -l "$ALL_SUBS" -silent -title -status-code 2>>"$ERROR_LOG" | tee "$LIVE_FILE" >>"$PROGRESS_LOG"
