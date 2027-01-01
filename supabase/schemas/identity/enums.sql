-- Identity: domain enums shared across features. Append new values only;
-- never reorder or rename in place. New table columns always go last.

create type goal_kind as enum ('fat_loss', 'muscle_gain', 'strength', 'general');
create type gender_kind as enum ('male', 'female', 'other', 'skip');
create type activity_status as enum ('completed', 'skipped');
create type activity_source as enum ('log');
create type commitment_kind as enum ('workout', 'habit', 'counter');
create type schedule_kind as enum ('exercise_group', 'food_group');
create type schedule_mode as enum ('replace', 'add');
create type attachment_kind as enum ('photo', 'video', 'link');
create type walk_kind as enum ('walk', 'run');
create type meal_status as enum ('consumed', 'skipped');
create type workout_result as enum ('success', 'failure');
