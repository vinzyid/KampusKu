<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

/**
 * Creates the test account listed in the README with a sample schedule
 * and tasks. Deadlines are relative to today so the demo always looks current.
 */
class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $user = User::updateOrCreate(
            ['email' => 'demo@kampusku.test'],
            [
                'name' => 'Mahasiswa Demo',
                'password' => 'kampusku123',
                'nim' => '2341720000',
                'study_program' => 'Teknik Informatika',
                'semester' => 5,
            ],
        );

        $user->tasks()->delete();
        $user->courses()->delete();

        $courses = collect([
            ['Pemrograman Mobile', 'Pak Hendra', 'Lab 3', 3, '07:30', '10:00', 3],
            ['Pemrograman Web Lanjut', 'Bu Sari', 'Lab 1', 3, '10:20', '12:00', 3],
            ['Basis Data Lanjut', 'Pak Dimas', 'R 2.04', 3, '13:00', '14:40', 2],
            ['Keamanan Informasi', 'Bu Ratna', 'R 3.01', 1, '08:00', '09:40', 2],
            ['Manajemen Proyek', 'Pak Arif', 'R 2.10', 2, '09:00', '10:40', 2],
            ['Statistika', 'Bu Wulan', 'R 1.02', 4, '13:00', '14:40', 2],
            ['Bahasa Inggris Profesi', 'Ms. Laura', 'R 1.05', 5, '07:30', '09:10', 2],
        ])->map(fn (array $c, int $i) => $user->courses()->create([
            'name' => $c[0], 'lecturer' => $c[1], 'room' => $c[2], 'day' => $c[3],
            'start_time' => $c[4], 'end_time' => $c[5], 'credits' => $c[6], 'color_index' => $i,
        ]))->keyBy('name');

        $tasks = [
            ['Proyek akhir KampusKu', 'Pemrograman Mobile', now()->addDays(2)->setTime(23, 59), 'high', false, [
                ['title' => 'Selesaikan CRUD jadwal dan tugas', 'minutes' => 120, 'done' => true],
                ['title' => 'Ambil tangkapan layar tiap halaman', 'minutes' => 30, 'done' => true],
                ['title' => 'Tulis README dan pemetaan modul', 'minutes' => 60, 'done' => false],
                ['title' => 'Susun PPT pengerjaan', 'minutes' => 120, 'done' => false],
            ]],
            ['Laporan normalisasi 3NF', 'Basis Data Lanjut', now()->addDay()->setTime(12, 0), 'medium', false, []],
            ['Analisis risiko aset TI', 'Keamanan Informasi', now()->addDays(5)->setTime(23, 59), 'medium', false, []],
            ['Gantt chart proyek kelompok', 'Manajemen Proyek', now()->addDays(8)->setTime(23, 59), 'low', false, []],
            ['REST API Laravel dengan Sanctum', 'Pemrograman Web Lanjut', now()->subDays(2), 'high', true, []],
            ['Latihan soal regresi linear', 'Statistika', now()->subDay()->setTime(23, 59), 'low', false, []],
        ];

        foreach ($tasks as [$title, $course, $deadline, $priority, $done, $steps]) {
            $user->tasks()->create([
                'title' => $title,
                'course_id' => $courses[$course]->id,
                'deadline' => $deadline,
                'priority' => $priority,
                'is_done' => $done,
                'steps' => $steps,
            ]);
        }
    }
}
