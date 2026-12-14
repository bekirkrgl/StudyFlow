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
[Route("api/courses/{courseId:int}/topics")]
public class TopicsController : ControllerBase
{
    private readonly StudyFlowDbContext _db;
    public TopicsController(StudyFlowDbContext db) => _db = db;

    private int UserId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    private Task<bool> OwnsCourse(int courseId) =>
        _db.Courses.AnyAsync(c => c.Id == courseId && c.UserId == UserId);

    [HttpGet]
    public async Task<IActionResult> List(int courseId)
    {
        if (!await OwnsCourse(courseId)) return NotFound();
        var items = await _db.Topics.AsNoTracking()
            .Where(t => t.CourseId == courseId)
            .OrderBy(t => t.Id)
            .Select(t => new { t.Id, t.CourseId, t.Title, t.IsCompleted })
            .ToListAsync();
        return Ok(items);
    }

    [HttpPost]
    public async Task<IActionResult> Create(int courseId, TopicInput input)
    {
        if (!await OwnsCourse(courseId)) return NotFound();
        if (string.IsNullOrWhiteSpace(input.Title)) return BadRequest("Konu adı gerekli.");
        var topic = new Topic
        {
            CourseId = courseId,
            Title = input.Title.Trim(),
            IsCompleted = input.IsCompleted,
            CreatedAt = DateTime.UtcNow
        };
        _db.Topics.Add(topic);
        await _db.SaveChangesAsync();
        return Ok(new { topic.Id, topic.CourseId, topic.Title, topic.IsCompleted });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int courseId, int id, TopicInput input)
    {
        if (!await OwnsCourse(courseId)) return NotFound();
        if (string.IsNullOrWhiteSpace(input.Title)) return BadRequest("Konu adı gerekli.");
        var topic = await _db.Topics.FirstOrDefaultAsync(t =>
            t.Id == id && t.CourseId == courseId);
        if (topic == null) return NotFound();
        topic.Title = input.Title.Trim();
        topic.IsCompleted = input.IsCompleted;
        await _db.SaveChangesAsync();
        return Ok(new { topic.Id, topic.Title, topic.IsCompleted });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int courseId, int id)
    {
        if (!await OwnsCourse(courseId)) return NotFound();
        var topic = await _db.Topics.FirstOrDefaultAsync(t =>
            t.Id == id && t.CourseId == courseId);
        if (topic == null) return NotFound();
        _db.Topics.Remove(topic);
        await _db.SaveChangesAsync();
        return NoContent();
    }
}

public class TopicInput
{
    [Required, MaxLength(150)]
    public string Title { get; set; } = string.Empty;
    public bool IsCompleted { get; set; }
}
