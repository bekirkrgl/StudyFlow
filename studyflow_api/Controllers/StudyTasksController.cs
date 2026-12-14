using System.ComponentModel.DataAnnotations;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudyFlow.Api.Data;
using StudyFlow.Api.Models;

namespace StudyFlow.Api.Controllers;

[ApiController]
[Authorize(Roles = "Student")]
[Route("api/tasks")]
public class StudyTasksController : ControllerBase
{
    private readonly StudyFlowDbContext _db;
    public StudyTasksController(StudyFlowDbContext db) => _db = db;
    private int UserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    private async Task<bool> CourseValid(int? courseId) =>
        !courseId.HasValue || await _db.Courses.AnyAsync(c =>
            c.Id == courseId.Value && c.UserId == UserId);

    private static bool TypeValid(string value) =>
        value is "Homework" or "Exam";

    [HttpGet]
    public async Task<IActionResult> List()
    {
        var items = await _db.Tasks.AsNoTracking()
            .Where(t => t.UserId == UserId)
            .OrderBy(t => t.IsCompleted).ThenBy(t => t.DueDate)
            .Select(t => new
            {
                t.Id, t.CourseId, t.Title, t.Description, t.TaskType,
                t.DueDate, t.IsCompleted
            }).ToListAsync();
        return Ok(items);
    }

    [HttpPost]
    public async Task<IActionResult> Create(StudyTaskInput input)
    {
        if (string.IsNullOrWhiteSpace(input.Title)) return BadRequest("Görev adı gerekli.");
        if (!TypeValid(input.TaskType)) return BadRequest("Görev tipi Homework veya Exam olmalı.");
        if (!await CourseValid(input.CourseId)) return BadRequest("Ders bulunamadı veya size ait değil.");
        var task = new StudyTask
        {
            UserId = UserId, CourseId = input.CourseId,
            Title = input.Title.Trim(), Description = input.Description?.Trim(),
            TaskType = input.TaskType, DueDate = input.DueDate,
            IsCompleted = input.IsCompleted, CreatedAt = DateTime.UtcNow
        };
        _db.Tasks.Add(task);
        await _db.SaveChangesAsync();
        return Ok(new { task.Id, task.Title });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, StudyTaskInput input)
    {
        var task = await _db.Tasks.FirstOrDefaultAsync(t =>
            t.Id == id && t.UserId == UserId);
        if (task == null) return NotFound();
        if (string.IsNullOrWhiteSpace(input.Title)) return BadRequest("Görev adı gerekli.");
        if (!TypeValid(input.TaskType)) return BadRequest("Görev tipi Homework veya Exam olmalı.");
        if (!await CourseValid(input.CourseId)) return BadRequest("Ders bulunamadı veya size ait değil.");
        task.Title = input.Title.Trim();
        task.Description = input.Description?.Trim();
        task.CourseId = input.CourseId;
        task.TaskType = input.TaskType;
        task.DueDate = input.DueDate;
        task.IsCompleted = input.IsCompleted;
        await _db.SaveChangesAsync();
        return Ok(new { task.Id, task.Title });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id)
    {
        var task = await _db.Tasks.FirstOrDefaultAsync(t =>
            t.Id == id && t.UserId == UserId);
        if (task == null) return NotFound();
        _db.Tasks.Remove(task);
        await _db.SaveChangesAsync();
        return NoContent();
    }
}

public class StudyTaskInput
{
    [Required, MaxLength(150)]
    public string Title { get; set; } = string.Empty;
    [MaxLength(500)]
    public string? Description { get; set; }
    [Required, MaxLength(30)]
    public string TaskType { get; set; } = "Homework";
    public int? CourseId { get; set; }
    public DateTime? DueDate { get; set; }
    public bool IsCompleted { get; set; }
}
