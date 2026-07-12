<?php

use App\Enums\ItemStatus;
use App\Enums\UserRole;
use App\Enums\Visibility;
use App\Models\Category;
use App\Models\Department;
use App\Models\RepositoryItem;
use App\Models\Tag;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $departments = collect([
            ['name' => 'Computer Science', 'code' => 'CSC', 'description' => 'Computing and software engineering'],
            ['name' => 'Engineering', 'code' => 'ENG', 'description' => 'General engineering faculty'],
            ['name' => 'Business Administration', 'code' => 'BUS', 'description' => 'Business and management studies'],
        ])->map(fn ($d) => Department::create($d));

        $categories = collect([
            ['name' => 'Thesis', 'slug' => 'thesis', 'icon' => 'school'],
            ['name' => 'Research Paper', 'slug' => 'research-paper', 'icon' => 'article'],
            ['name' => 'Project Report', 'slug' => 'project-report', 'icon' => 'folder'],
            ['name' => 'Presentation', 'slug' => 'presentation', 'icon' => 'slideshow'],
        ])->map(fn ($c) => Category::create($c));

        $tags = collect(['AI', 'Machine Learning', 'Web Development', 'Mobile', 'Database', 'Security'])
            ->map(fn ($name) => Tag::create(['name' => $name, 'slug' => Str::slug($name)]));

        $admin = User::create([
            'name' => 'System Admin',
            'email' => 'admin@repository.local',
            'password' => Hash::make('password'),
            'role' => UserRole::Admin,
            'department_id' => $departments[0]->id,
        ]);

        $lecturer = User::create([
            'name' => 'Dr. Jane Lecturer',
            'email' => 'lecturer@repository.local',
            'password' => Hash::make('password'),
            'role' => UserRole::Lecturer,
            'department_id' => $departments[0]->id,
        ]);

        $student = User::create([
            'name' => 'John Student',
            'email' => 'student@repository.local',
            'password' => Hash::make('password'),
            'role' => UserRole::Student,
            'department_id' => $departments[0]->id,
        ]);

        foreach ([
            ['title' => 'AI-Powered Repository System', 'abstract' => 'A comprehensive digital repository for academic submissions.'],
            ['title' => 'Mobile Learning in Higher Education', 'abstract' => 'Research on mobile apps for university students.'],
            ['title' => 'Secure Document Management', 'abstract' => 'Best practices for securing institutional documents.'],
        ] as $index => $data) {
            $item = RepositoryItem::create([
                'user_id' => $student->id,
                'category_id' => $categories[$index % $categories->count()]->id,
                'title' => $data['title'],
                'slug' => Str::slug($data['title']),
                'abstract' => $data['abstract'],
                'year' => 2025,
                'language' => 'en',
                'visibility' => Visibility::Public,
                'status' => ItemStatus::Published,
                'view_count' => rand(10, 500),
                'download_count' => rand(5, 200),
                'published_at' => now()->subDays(rand(1, 30)),
            ]);

            $item->authors()->create([
                'name' => $student->name,
                'email' => $student->email,
                'is_primary' => true,
            ]);

            $item->tags()->attach($tags->random(2)->pluck('id'));
        }

        unset($admin, $lecturer, $student);
    }
}
